cmake_minimum_required(VERSION 3.16)
project(indi_qhy8 CXX C)

# Stand-alone INDI driver for the original QHY8. Builds against an installed INDI and QHY SDK and
# installs next to the regular indi_qhy_ccd driver without replacing any of its files.

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake_modules/")
include(GNUInstallDirs)

find_package(CFITSIO REQUIRED)
find_package(INDI REQUIRED)
find_package(QHY REQUIRED)
find_package(ZLIB REQUIRED)
find_package(Nova REQUIRED)
find_package(USB1 REQUIRED)
find_package(Threads REQUIRED)

if(NOT EXISTS "${INDI_INCLUDE_DIR}/hotplugmanager.h")
    message(FATAL_ERROR "The INDI in ${INDI_INCLUDE_DIR} is too old: this driver needs INDI 2.2.6 or newer.")
endif()

# Version of the indi_qhy_ccd driver this one is based on
set(INDI_QHY_VERSION_MAJOR 2)
set(INDI_QHY_VERSION_MINOR 10)

configure_file(config.h.cmake ${CMAKE_CURRENT_BINARY_DIR}/config.h)
configure_file(indi_qhy8.xml.cmake ${CMAKE_CURRENT_BINARY_DIR}/indi_qhy8.xml)

include_directories(${CMAKE_CURRENT_BINARY_DIR} ${CMAKE_CURRENT_SOURCE_DIR} ${INDI_INCLUDE_DIR}
    ${CFITSIO_INCLUDE_DIR} ${QHY_INCLUDE_DIR} ${USB1_INCLUDE_DIRS} ${NOVA_INCLUDE_DIRS})
add_definitions(-DCALLBACK_MODE_SUPPORT -D__CPP_MODE__)
include(CMakeCommon)
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wno-error")

if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    # libqhyccd is not linked against libpthread itself
    set(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -Wl,--no-as-needed")
endif()

add_executable(indi_qhy8_ccd qhy_ccd.cpp qhy_ccd_hotplug_handler.cpp)
target_link_libraries(indi_qhy8_ccd ${INDI_LIBRARIES} ${CFITSIO_LIBRARIES} ${QHY_LIBRARIES}
    ${USB1_LIBRARIES} ${NOVA_LIBRARIES} ${ZLIB_LIBRARIES} ${CMAKE_THREAD_LIBS_INIT})
if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
    target_link_libraries(indi_qhy8_ccd rt)
endif()

install(TARGETS indi_qhy8_ccd RUNTIME DESTINATION bin)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/indi_qhy8.xml DESTINATION ${INDI_DATA_DIR})
