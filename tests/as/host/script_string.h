#ifndef WE_TEST_SCRIPT_STRING_H
#define WE_TEST_SCRIPT_STRING_H

#include <angelscript.h>

#include <string>

// Warfork exposes String as a reference-counted script object.  This is the
// closest vanilla AngelScript equivalent: it supports string literals,
// automatic String variables, and explicit String@ handles.
void RegisterWarforkString(asIScriptEngine *engine);

// Test-host diagnostics receive the script object; copy its text without
// exposing the native representation to the rest of the host.
std::string CopyScriptString(const void *object);

#endif
