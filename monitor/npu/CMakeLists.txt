cmake_minimum_required(VERSION 3.16)
project(ksystemstats_npu LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)

# Sin esto, ECM instala en lib/qt en vez de lib/qt6
set(QT_MAJOR_VERSION 6)
set(QT_DEFAULT_MAJOR_VERSION 6)

find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
find_package(Qt6 REQUIRED COMPONENTS Core)
find_package(KF6 REQUIRED COMPONENTS CoreAddons)
find_package(KSysGuard REQUIRED)

add_library(ksystemstats_plugin_npu MODULE npuplugin.cpp)
target_link_libraries(ksystemstats_plugin_npu Qt6::Core KF6::CoreAddons KSysGuard::SystemStats)
install(TARGETS ksystemstats_plugin_npu DESTINATION ${KDE_INSTALL_PLUGINDIR}/ksystemstats)
