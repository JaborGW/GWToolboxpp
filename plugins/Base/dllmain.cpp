#include <Windows.h>

#include "ToolboxPlugin.h"

namespace {
    HMODULE GwcaModule(const HMODULE plugin)
    {
#ifdef GWTOOLBOX_PLUGINS_OPEN_GWCA
        // The open GWCA lives next to the plugin; it pins itself once it hooks anything, so it is never unloaded.
        wchar_t path[MAX_PATH];
        const auto length = GetModuleFileNameW(plugin, path, MAX_PATH);
        if (!length || length >= MAX_PATH) {
            return nullptr;
        }
        auto* name = wcsrchr(path, L'\\');
        if (!name || wcscpy_s(name + 1, MAX_PATH - (name + 1 - path), L"gwca_open.dll") != 0) {
            return nullptr;
        }
        return LoadLibraryExW(path, nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
#else
        (void)plugin;
        return GetModuleHandleW(L"gwca.dll");
#endif
    }
}

DLLAPI BOOL WINAPI DllMain(const HMODULE hModule, const DWORD reason, LPVOID)
{
    switch (reason) {
        case DLL_PROCESS_ATTACH:
            if (GW::Runtime::BindGWCA(GwcaModule(hModule), &GW::Runtime::api) != GW::Runtime::Status::Success) {
                return FALSE;
            }
            plugin_handle = hModule;
            break;
        case DLL_PROCESS_DETACH:
            GW::Runtime::api = {};
            break;
        case DLL_THREAD_ATTACH:
            break;
        case DLL_THREAD_DETACH:
            break;
        default:
            break;
    }

    return TRUE;
}
