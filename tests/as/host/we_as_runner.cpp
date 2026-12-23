#include <angelscript.h>
#include <scriptarray.h>
#include <scriptbuilder.h>

#include "script_string.h"

#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>

namespace {

struct Diagnostic {
    int type;
    std::string section;
    int row;
    int col;
    std::string message;
};

struct CompileResult {
    bool ok = false;
    int errors = 0;
    int warnings = 0;
    std::vector<Diagnostic> diagnostics;
    std::vector<std::string> tests;
    std::vector<unsigned char> bytecode;
};

std::string describe(const Diagnostic &d) {
    const char *kind = d.type == asMSGTYPE_ERROR ? "error" : (d.type == asMSGTYPE_WARNING ? "warning" : "info");
    std::ostringstream out;
    out << (d.section.empty() ? "<script>" : d.section) << ":" << d.row << ":" << d.col
        << ": " << kind << ": " << d.message;
    return out.str();
}

void messageCallback(const asSMessageInfo *msg, void *userData) {
    auto *result = static_cast<CompileResult *>(userData);
    Diagnostic d{msg->type, msg->section ? msg->section : "", static_cast<int>(msg->row),
                 static_cast<int>(msg->col), msg->message ? msg->message : ""};
    result->diagnostics.push_back(d);
    if (msg->type == asMSGTYPE_ERROR) {
        ++result->errors;
    } else if (msg->type == asMSGTYPE_WARNING) {
        ++result->warnings;
    }
}

bool readFile(const std::string &path, std::string &out, std::string &error) {
    std::ifstream input(path, std::ios::binary);
    if (!input) {
        error = "cannot open script: " + path;
        return false;
    }
    std::ostringstream buffer;
    buffer << input.rdbuf();
    out = buffer.str();
    return true;
}

struct RunState {
    std::vector<std::string> failures;
};

RunState *g_current = nullptr;

void nativeFail(const void *message) {
    if (g_current) {
        g_current->failures.push_back(CopyScriptString(message));
    }
}

struct MemoryStream final : asIBinaryStream {
    std::vector<unsigned char> bytes;
    std::size_t pos = 0;

    int Write(const void *data, asUINT size) override {
        if (size == 0) return 0;
        const auto *begin = static_cast<const unsigned char *>(data);
        if (pos + size > bytes.size()) bytes.resize(pos + size);
        std::memcpy(bytes.data() + pos, begin, size);
        pos += size;
        return 0;
    }

    int Read(void *data, asUINT size) override {
        if (size == 0) return 0;
        if (pos + size > bytes.size()) return asERROR;
        std::memcpy(data, bytes.data() + pos, size);
        pos += size;
        return 0;
    }
};

void registerCommon(asIScriptEngine *engine) {
    RegisterWarforkString(engine);
    RegisterScriptArray(engine, true);
    engine->SetEngineProperty(asEP_ALLOW_UNSAFE_REFERENCES, true);
    int r = engine->RegisterGlobalFunction("void __WE_AS_Fail(const String &in)",
                                           asFUNCTION(nativeFail), asCALL_CDECL);
    if (r < 0) std::abort();
}

CompileResult compileFiles(const std::string &moduleName, const std::vector<std::string> &files) {
    CompileResult result;
    asIScriptEngine *engine = asCreateScriptEngine();
    if (!engine) {
        result.diagnostics.push_back({asMSGTYPE_ERROR, "", 0, 0, "could not create AngelScript engine"});
        result.errors = 1;
        return result;
    }
    engine->SetMessageCallback(asFUNCTION(messageCallback), &result, asCALL_CDECL);
    registerCommon(engine);

    CScriptBuilder builder;
    int r = builder.StartNewModule(engine, moduleName.c_str());
    if (r < 0) {
        result.diagnostics.push_back({asMSGTYPE_ERROR, "", 0, 0, "could not start script module"});
        result.errors++;
        engine->ShutDownAndRelease();
        return result;
    }

    for (const std::string &path : files) {
        std::string source;
        std::string error;
        if (!readFile(path, source, error)) {
            result.diagnostics.push_back({asMSGTYPE_ERROR, path, 0, 0, error});
            result.errors++;
            engine->ShutDownAndRelease();
            return result;
        }
        r = builder.AddSectionFromMemory(path.c_str(), source.c_str(), static_cast<unsigned>(source.size()));
        if (r < 0) {
            result.errors++;
        }
    }

    if (result.errors) {
        engine->ShutDownAndRelease();
        return result;
    }

    r = builder.BuildModule();
    if (r < 0) {
        if (result.errors == 0) result.errors = 1;
        engine->ShutDownAndRelease();
        return result;
    }

    asIScriptModule *module = engine->GetModule(moduleName.c_str());
    if (!module) {
        result.diagnostics.push_back({asMSGTYPE_ERROR, "", 0, 0, "module disappeared after compilation"});
        result.errors++;
        engine->ShutDownAndRelease();
        return result;
    }

    const asUINT functionCount = module->GetFunctionCount();
    for (asUINT i = 0; i < functionCount; ++i) {
        asIScriptFunction *fn = module->GetFunctionByIndex(i);
        if (!fn) continue;
        std::string name = fn->GetName();
        std::string decl = fn->GetDeclaration(true, true, true);
        if (name.rfind("test_", 0) == 0 && decl.find("void test_") == 0) {
            result.tests.push_back(name);
        }
    }

    MemoryStream out;
    r = module->SaveByteCode(&out);
    if (r < 0) {
        result.diagnostics.push_back({asMSGTYPE_ERROR, "", 0, 0, "could not save compiled module"});
        result.errors++;
        engine->ShutDownAndRelease();
        return result;
    }
    result.bytecode = std::move(out.bytes);
    engine->ShutDownAndRelease();
    result.ok = result.errors == 0;
    return result;
}

bool runOne(const std::string &moduleName, const std::vector<unsigned char> &bytecode,
            const std::string &testName, std::vector<std::string> &failures, std::string &crash) {
    failures.clear();
    crash.clear();
    asIScriptEngine *engine = asCreateScriptEngine();
    if (!engine) {
        crash = "could not create AngelScript engine";
        return false;
    }
    registerCommon(engine);

    CompileResult ignored;
    engine->SetMessageCallback(asFUNCTION(messageCallback), &ignored, asCALL_CDECL);
    MemoryStream in;
    in.bytes = bytecode;
    asIScriptModule *module = engine->GetModule(moduleName.c_str(), asGM_ALWAYS_CREATE);
    int r = module ? module->LoadByteCode(&in) : asERROR;
    if (r < 0) {
        crash = "could not load compiled bytecode";
        engine->ShutDownAndRelease();
        return false;
    }
    asIScriptFunction *function = module ? module->GetFunctionByName(testName.c_str()) : nullptr;
    if (!function) {
        crash = "test function missing: " + testName;
        engine->ShutDownAndRelease();
        return false;
    }

    RunState state;
    g_current = &state;
    asIScriptContext *ctx = engine->CreateContext();
    r = ctx->Prepare(function);
    if (r >= 0) {
        r = ctx->Execute();
    }
    if (r != asEXECUTION_FINISHED) {
        std::ostringstream message;
        if (r == asEXECUTION_EXCEPTION) {
            message << "uncaught script exception";
            const char *exception = ctx->GetExceptionString();
            if (exception && *exception) message << ": " << exception;
        } else {
            message << "script execution failed (code " << r << ")";
        }
        asIScriptFunction *where = ctx->GetExceptionFunction();
        if (where) {
            message << " in " << where->GetDeclaration(true, true, true)
                    << " (line " << ctx->GetLineNumber() << ")";
        } else {
            message << " at line " << ctx->GetLineNumber();
        }
        crash = message.str();
    }
    ctx->Release();
    g_current = nullptr;

    failures = state.failures;
    engine->ShutDownAndRelease();
    return crash.empty() && failures.empty();
}

void printCompileDiagnostics(const CompileResult &result, bool verbose) {
    for (const Diagnostic &d : result.diagnostics) {
        if (!verbose && d.type != asMSGTYPE_ERROR) continue;
        std::fprintf(stderr, "%s\n", describe(d).c_str());
    }
}

void usage() {
    std::fprintf(stderr,
                 "usage: we-as-runner compile [--module NAME] [--verbose] FILE...\n"
                 "       we-as-runner run [--module NAME] [--filter SUBSTR] [--verbose] FILE...\n");
}

} // namespace

int main(int argc, char **argv) {
    if (argc < 2) {
        usage();
        return 2;
    }
    std::string mode = argv[1];
    std::string moduleName = "we_test";
    std::string filter;
    bool verbose = false;
    std::vector<std::string> files;
    for (int i = 2; i < argc; ++i) {
        std::string arg = argv[i];
        if (arg == "--module" && i + 1 < argc) {
            moduleName = argv[++i];
        } else if (arg == "--filter" && i + 1 < argc) {
            filter = argv[++i];
        } else if (arg == "--verbose") {
            verbose = true;
        } else if (arg == "--") {
            for (++i; i < argc; ++i) files.emplace_back(argv[i]);
            break;
        } else {
            files.emplace_back(arg);
        }
    }
    if (files.empty() || (mode != "compile" && mode != "run")) {
        usage();
        return 2;
    }

    CompileResult result = compileFiles(moduleName, files);
    printCompileDiagnostics(result, verbose);
    if (!result.ok) {
        return 1;
    }
    if (mode == "compile") {
        std::printf("compiled %zu file(s), %zu test(s), %d warning(s)\n",
                    files.size(), result.tests.size(), result.warnings);
        return 0;
    }

    if (result.tests.empty()) {
        std::printf("0 tests (0.0s)\n");
        return 0;
    }

    int selected = 0;
    int failed = 0;
    for (const std::string &test : result.tests) {
        if (!filter.empty() && test.find(filter) == std::string::npos) {
            continue;
        }
        ++selected;
        std::vector<std::string> failures;
        std::string crash;
        bool ok = runOne(moduleName, result.bytecode, test, failures, crash);
        if (ok) {
            std::printf("ok - %s\n", test.c_str());
        } else {
            ++failed;
            std::printf("not ok - %s\n", test.c_str());
            if (!crash.empty()) {
                std::printf("  ! %s\n", crash.c_str());
            }
            for (const std::string &failure : failures) {
                std::printf("  - %s\n", failure.c_str());
            }
        }
    }
    if (selected == 0 && !filter.empty()) {
        std::printf("no tests matched filter '%s'\n", filter.c_str());
        return 1;
    }
    std::printf("%d passed, %d failed, %d total\n", selected - failed, failed, selected);
    return failed == 0 ? 0 : 1;
}
