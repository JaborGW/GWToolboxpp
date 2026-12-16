include_guard()

# release: the pinned release's own headers. open: the open GWCA checkout's, the same headers plus compile-time
# contracts (its docs/contracts.md). Both bind the same gwca.dll.
set(GWTOOLBOX_GWCA_HEADERS "open" CACHE STRING "GWCA headers to build against: release or open")
set_property(CACHE GWTOOLBOX_GWCA_HEADERS PROPERTY STRINGS release open)
set(GWCA_OPEN_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../../GWCA" CACHE PATH "gwca_open checkout (branch open-abi)")
set(GWCA_RELEASE_DIR "${CMAKE_CURRENT_LIST_DIR}/../Dependencies/GWCA")

if(GWTOOLBOX_GWCA_HEADERS STREQUAL "release")
    set(GWCA_INCLUDE_DIR "${GWCA_RELEASE_DIR}/include")
elseif(GWTOOLBOX_GWCA_HEADERS STREQUAL "open")
    set(GWCA_INCLUDE_DIR "${GWCA_OPEN_SOURCE_DIR}/include")
    if(NOT EXISTS "${GWCA_INCLUDE_DIR}/GWCA/Utilities/Contracts.h")
        message(FATAL_ERROR "No open GWCA checkout (branch open-abi) at ${GWCA_OPEN_SOURCE_DIR}: set GWCA_OPEN_SOURCE_DIR, "
                            "or build against the release's headers with -DGWTOOLBOX_GWCA_HEADERS=release")
    endif()
else()
    message(FATAL_ERROR "GWTOOLBOX_GWCA_HEADERS must be release or open, not '${GWTOOLBOX_GWCA_HEADERS}'")
endif()

# gwca.dll refuses to bind code built against another release's headers, so a mismatch would only show in game.
file(READ "${GWCA_RELEASE_DIR}/gwca.json" gwca_pin)
string(JSON pinned_abi GET "${gwca_pin}" abi)
file(STRINGS "${GWCA_INCLUDE_DIR}/GWCA/Utilities/Version.h" header_abi REGEX "^#define GWCA_ABI_VERSION ")
string(REGEX REPLACE "^#define GWCA_ABI_VERSION (0x[0-9A-Fa-f]+)u?.*$" "\\1" header_abi "${header_abi}")
string(TOUPPER "${pinned_abi}" pinned_abi_upper)
string(TOUPPER "${header_abi}" header_abi_upper)
if(NOT pinned_abi_upper STREQUAL header_abi_upper)
    message(FATAL_ERROR "The ${GWTOOLBOX_GWCA_HEADERS} GWCA headers (${GWCA_INCLUDE_DIR}) are ABI ${header_abi}, but the "
                        "embedded gwca.dll is ${pinned_abi} (Dependencies/GWCA/gwca.json); gwca.dll would refuse to bind")
endif()
message(STATUS "GWCA headers: ${GWTOOLBOX_GWCA_HEADERS} (${GWCA_INCLUDE_DIR}, ABI ${header_abi})")

add_library(gwca INTERFACE)
target_include_directories(gwca INTERFACE "${GWCA_INCLUDE_DIR}")
target_compile_features(gwca INTERFACE cxx_std_20)
