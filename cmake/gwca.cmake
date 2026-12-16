include_guard()

# The open GWCA's headers are the pinned release's plus compile-time contracts (its docs/contracts.md), same ABI.
set(GWCA_OPEN_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../../GWCA" CACHE PATH "gwca_open checkout (branch open-abi)")
set(GWCA_INCLUDE_DIR "${GWCA_OPEN_SOURCE_DIR}/include")
if(NOT EXISTS "${GWCA_INCLUDE_DIR}/GWCA/Utilities/Contracts.h")
    message(FATAL_ERROR "The GWCA headers come from the open GWCA checkout (branch open-abi): set GWCA_OPEN_SOURCE_DIR")
endif()

add_library(gwca INTERFACE)
target_include_directories(gwca INTERFACE "${GWCA_INCLUDE_DIR}")
target_compile_features(gwca INTERFACE cxx_std_20)
