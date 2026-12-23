#include "script_string.h"

#include <algorithm>
#include <atomic>
#include <cctype>
#include <cerrno>
#include <climits>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <type_traits>

namespace {

class ScriptString {
public:
    mutable std::atomic<int> refs{1};
    std::string value;

    ScriptString() = default;
    explicit ScriptString(const std::string &s) : value(s) {}
    ScriptString(const ScriptString &other) : value(other.value) {}
    ScriptString(const char *data, unsigned length) : value(data, length) {}

    void addRef() const { ++refs; }
    void release() const {
        if (--refs == 0) {
            delete this;
        }
    }

    ScriptString &assign(const ScriptString &other) {
        if (this != &other) {
            value = other.value;
        }
        return *this;
    }

    ScriptString &append(const ScriptString &other) {
        value += other.value;
        return *this;
    }
};

ScriptString *newString() {
    return new ScriptString();
}

ScriptString *copyString(const ScriptString &other) {
    return new ScriptString(other);
}

ScriptString *addStrings(const ScriptString &a, const ScriptString &b) {
    return new ScriptString(a.value + b.value);
}

template <typename T>
ScriptString *addStringNumber(const ScriptString &a, T b) {
    char buffer[96];
    if constexpr (std::is_same_v<T, bool>) {
        std::snprintf(buffer, sizeof(buffer), "%s", b ? "true" : "false");
    } else if constexpr (std::is_same_v<T, float>) {
        std::snprintf(buffer, sizeof(buffer), "%g", static_cast<double>(b));
    } else if constexpr (std::is_unsigned_v<T>) {
        std::snprintf(buffer, sizeof(buffer), "%llu", static_cast<unsigned long long>(b));
    } else {
        std::snprintf(buffer, sizeof(buffer), "%lld", static_cast<long long>(b));
    }
    return new ScriptString(a.value + buffer);
}

template <typename T>
ScriptString *addNumberString(T a, const ScriptString &b) {
    ScriptString number;
    if constexpr (std::is_same_v<T, bool>) {
        number.value = a ? "true" : "false";
    } else if constexpr (std::is_same_v<T, float>) {
        char buffer[96];
        std::snprintf(buffer, sizeof(buffer), "%g", static_cast<double>(a));
        number.value = buffer;
    } else if constexpr (std::is_unsigned_v<T>) {
        number.value = std::to_string(static_cast<unsigned long long>(a));
    } else {
        number.value = std::to_string(static_cast<long long>(a));
    }
    number.value += b.value;
    return new ScriptString(number.value);
}

ScriptString &assignInt(ScriptString &dest, int v) {
    dest.value = std::to_string(v);
    return dest;
}

ScriptString &assignUInt(ScriptString &dest, unsigned v) {
    dest.value = std::to_string(v);
    return dest;
}

ScriptString &assignFloat(ScriptString &dest, float v) {
    char buffer[96];
    std::snprintf(buffer, sizeof(buffer), "%g", static_cast<double>(v));
    dest.value = buffer;
    return dest;
}

ScriptString &appendInt(ScriptString &dest, int v) {
    dest.value += std::to_string(v);
    return dest;
}

ScriptString &appendUInt(ScriptString &dest, unsigned v) {
    dest.value += std::to_string(v);
    return dest;
}

ScriptString &appendFloat(ScriptString &dest, float v) {
    char buffer[96];
    std::snprintf(buffer, sizeof(buffer), "%g", static_cast<double>(v));
    dest.value += buffer;
    return dest;
}

bool equals(const ScriptString &a, const ScriptString &b) {
    return a.value == b.value;
}

int compare(const ScriptString &a, const ScriptString &b) {
    if (a.value < b.value) return -1;
    if (a.value > b.value) return 1;
    return 0;
}

unsigned length(const ScriptString &s) {
    return static_cast<unsigned>(s.value.size());
}

ScriptString *substrFrom(const ScriptString &s, unsigned start) {
    if (start >= s.value.size()) {
        return new ScriptString();
    }
    return new ScriptString(s.value.substr(start));
}

ScriptString *substrCount(const ScriptString &s, unsigned start, unsigned count) {
    if (start >= s.value.size()) {
        return new ScriptString();
    }
    return new ScriptString(s.value.substr(start, count));
}

ScriptString *toLower(const ScriptString &s) {
    std::string result = s.value;
    std::transform(result.begin(), result.end(), result.begin(), [](unsigned char c) {
        return static_cast<char>(std::tolower(c));
    });
    return new ScriptString(result);
}

bool isNumerical(const ScriptString &s) {
    if (s.value.empty()) {
        return false;
    }
    return std::all_of(s.value.begin(), s.value.end(), [](unsigned char c) {
        return std::isdigit(c) != 0;
    });
}

int toInt(const ScriptString &s) {
    if (s.value.empty()) {
        return 0;
    }
    errno = 0;
    char *end = nullptr;
    long long parsed = std::strtoll(s.value.c_str(), &end, 10);
    if (parsed > INT_MAX) return INT_MAX;
    if (parsed < INT_MIN) return INT_MIN;
    return static_cast<int>(parsed);
}

float toFloat(const ScriptString &s) {
    if (s.value.empty()) {
        return 0.0f;
    }
    return static_cast<float>(std::strtod(s.value.c_str(), nullptr));
}

// Warfork tokens are separated by spaces and tabs. Missing tokens are "".
ScriptString *getToken(const ScriptString &s, unsigned index) {
    unsigned token = 0;
    std::size_t pos = 0;
    while (pos < s.value.size()) {
        while (pos < s.value.size() && (s.value[pos] == ' ' || s.value[pos] == '\t')) {
            ++pos;
        }
        if (pos >= s.value.size()) {
            break;
        }
        const std::size_t start = pos;
        while (pos < s.value.size() && s.value[pos] != ' ' && s.value[pos] != '\t') {
            ++pos;
        }
        if (token == index) {
            return new ScriptString(s.value.substr(start, pos - start));
        }
        ++token;
    }
    return new ScriptString();
}

void resize(ScriptString &s, unsigned newSize) {
    s.value.resize(newSize, '\0');
}

ScriptString *removeColorTokens(const ScriptString &s) {
    std::string result;
    result.reserve(s.value.size());
    for (std::size_t i = 0; i < s.value.size(); ++i) {
        if (s.value[i] == '^' && i + 1 < s.value.size()) {
            ++i;
            continue;
        }
        result.push_back(s.value[i]);
    }
    return new ScriptString(result);
}

class ScriptStringFactory final : public asIStringFactory {
public:
    const void *GetStringConstant(const char *data, asUINT length) override {
        return new ScriptString(data, length);
    }

    int ReleaseStringConstant(const void *str) override {
        if (!str) return asERROR;
        static_cast<const ScriptString *>(str)->release();
        return asSUCCESS;
    }

    int GetRawStringData(const void *str, char *data, asUINT *length) const override {
        if (!str) return asERROR;
        const auto *s = static_cast<const ScriptString *>(str);
        if (length) *length = static_cast<asUINT>(s->value.size());
        if (data && !s->value.empty()) {
            std::memcpy(data, s->value.data(), s->value.size());
        }
        return asSUCCESS;
    }
};

ScriptStringFactory g_factory;

void check(int r, const char *what) {
    if (r < 0) {
        std::fprintf(stderr, "failed to register String API: %s (code %d)\n", what, r);
        std::abort();
    }
}

} // namespace

std::string CopyScriptString(const void *object) {
    if (!object) return "<null>";
    return static_cast<const ScriptString *>(object)->value;
}

void RegisterWarforkString(asIScriptEngine *engine) {
    check(engine->RegisterObjectType("String", 0, asOBJ_REF), "type");
    check(engine->RegisterObjectBehaviour("String", asBEHAVE_FACTORY, "String @f()",
                                         asFUNCTION(newString), asCALL_CDECL), "default factory");
    check(engine->RegisterObjectBehaviour("String", asBEHAVE_FACTORY, "String @f(const String &in)",
                                         asFUNCTION(copyString), asCALL_CDECL), "copy factory");
    check(engine->RegisterObjectBehaviour("String", asBEHAVE_ADDREF, "void f()",
                                         asMETHOD(ScriptString, addRef), asCALL_THISCALL), "addref");
    check(engine->RegisterObjectBehaviour("String", asBEHAVE_RELEASE, "void f()",
                                         asMETHOD(ScriptString, release), asCALL_THISCALL), "release");
    check(engine->RegisterStringFactory("String", &g_factory), "string factory");

    check(engine->RegisterObjectMethod("String", "String &opAssign(const String &in)",
                                       asMETHOD(ScriptString, assign), asCALL_THISCALL), "assign");
    check(engine->RegisterObjectMethod("String", "String &opAddAssign(const String &in)",
                                       asMETHOD(ScriptString, append), asCALL_THISCALL), "add assign");
    check(engine->RegisterObjectMethod("String", "String @opAdd(const String &in) const",
                                       asFUNCTION(addStrings), asCALL_CDECL_OBJFIRST), "add string");
    check(engine->RegisterObjectMethod("String", "String @opAdd(int) const",
                                       asFUNCTION((addStringNumber<int>)), asCALL_CDECL_OBJFIRST), "add int");
    check(engine->RegisterObjectMethod("String", "String @opAdd(uint) const",
                                       asFUNCTION((addStringNumber<unsigned>)), asCALL_CDECL_OBJFIRST), "add uint");
    check(engine->RegisterObjectMethod("String", "String @opAdd(float) const",
                                       asFUNCTION((addStringNumber<float>)), asCALL_CDECL_OBJFIRST), "add float");
    check(engine->RegisterObjectMethod("String", "String @opAdd(bool) const",
                                       asFUNCTION((addStringNumber<bool>)), asCALL_CDECL_OBJFIRST), "add bool");
    check(engine->RegisterObjectMethod("String", "String @opAdd_r(int) const",
                                       asFUNCTION((addNumberString<int>)), asCALL_CDECL_OBJLAST), "radd int");
    check(engine->RegisterObjectMethod("String", "String @opAdd_r(uint) const",
                                       asFUNCTION((addNumberString<unsigned>)), asCALL_CDECL_OBJLAST), "radd uint");
    check(engine->RegisterObjectMethod("String", "String @opAdd_r(float) const",
                                       asFUNCTION((addNumberString<float>)), asCALL_CDECL_OBJLAST), "radd float");
    check(engine->RegisterObjectMethod("String", "String &opAssign(int)",
                                       asFUNCTION(assignInt), asCALL_CDECL_OBJFIRST), "assign int");
    check(engine->RegisterObjectMethod("String", "String &opAssign(uint)",
                                       asFUNCTION(assignUInt), asCALL_CDECL_OBJFIRST), "assign uint");
    check(engine->RegisterObjectMethod("String", "String &opAssign(float)",
                                       asFUNCTION(assignFloat), asCALL_CDECL_OBJFIRST), "assign float");
    check(engine->RegisterObjectMethod("String", "String &opAddAssign(int)",
                                       asFUNCTION(appendInt), asCALL_CDECL_OBJFIRST), "append int");
    check(engine->RegisterObjectMethod("String", "String &opAddAssign(uint)",
                                       asFUNCTION(appendUInt), asCALL_CDECL_OBJFIRST), "append uint");
    check(engine->RegisterObjectMethod("String", "String &opAddAssign(float)",
                                       asFUNCTION(appendFloat), asCALL_CDECL_OBJFIRST), "append float");
    check(engine->RegisterObjectMethod("String", "bool opEquals(const String &in) const",
                                       asFUNCTION(equals), asCALL_CDECL_OBJFIRST), "equals");
    check(engine->RegisterObjectMethod("String", "int opCmp(const String &in) const",
                                       asFUNCTION(compare), asCALL_CDECL_OBJFIRST), "compare");

    check(engine->RegisterObjectMethod("String", "uint len() const",
                                       asFUNCTION(length), asCALL_CDECL_OBJFIRST), "len");
    check(engine->RegisterObjectMethod("String", "String @substr(uint) const",
                                       asFUNCTION(substrFrom), asCALL_CDECL_OBJFIRST), "substr(start)");
    check(engine->RegisterObjectMethod("String", "String @substr(uint, uint) const",
                                       asFUNCTION(substrCount), asCALL_CDECL_OBJFIRST), "substr(start,count)");
    check(engine->RegisterObjectMethod("String", "String @tolower() const",
                                       asFUNCTION(toLower), asCALL_CDECL_OBJFIRST), "tolower");
    check(engine->RegisterObjectMethod("String", "bool isNumerical() const",
                                       asFUNCTION(isNumerical), asCALL_CDECL_OBJFIRST), "isNumerical");
    check(engine->RegisterObjectMethod("String", "int toInt() const",
                                       asFUNCTION(toInt), asCALL_CDECL_OBJFIRST), "toInt");
    check(engine->RegisterObjectMethod("String", "float toFloat() const",
                                       asFUNCTION(toFloat), asCALL_CDECL_OBJFIRST), "toFloat");
    check(engine->RegisterObjectMethod("String", "String @getToken(uint) const",
                                       asFUNCTION(getToken), asCALL_CDECL_OBJFIRST), "getToken");
    check(engine->RegisterObjectMethod("String", "void resize(uint)",
                                       asFUNCTION(resize), asCALL_CDECL_OBJFIRST), "resize");
    check(engine->RegisterObjectMethod("String", "String @removeColorTokens() const",
                                       asFUNCTION(removeColorTokens), asCALL_CDECL_OBJFIRST), "removeColorTokens");
}