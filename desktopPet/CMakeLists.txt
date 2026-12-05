cmake_minimum_required(VERSION 3.16)

project(desktopPet VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(WIN32 AND NOT EMSCRIPTEN)
    enable_language(RC)
    configure_file(app_icon.rc.in "${CMAKE_CURRENT_BINARY_DIR}/app_icon.rc" @ONLY)
endif()

find_package(Qt6 REQUIRED COMPONENTS Quick)

qt_standard_project_setup(REQUIRES 6.10)

# Content of downloaded design from Figma to Qt or similar
if (EXISTS "${CMAKE_CURRENT_LIST_DIR}/importedcontent/CMakeLists.txt")
    add_subdirectory(${CMAKE_CURRENT_LIST_DIR}/importedcontent)
endif()

qt_add_executable(appdesktopPet
    main.cpp
)

qt_add_qml_module(appdesktopPet
    URI desktopPet
    SOURCES
        services/ShareService.cpp
        services/ShareService.h
    QML_FILES
        MainWindow.qml
        components/ContentView.qml
        components/ModeSelector.qml
        components/PetCharacter.qml
        components/PetStage.qml
        components/PrimaryActionButton.qml
        components/SourceAnimation.qml
        components/SpeechBubble.qml
        components/TouchAnimation.qml
        modes/everyday/EverydayMode.qml
        modes/mofumofuDaisakusen/Snack.qml
        modes/mofumofuDaisakusen/SnackEatEffect.qml
        modes/mofumofuDaisakusen/MofumofuDaisakusenGameOver.qml
        modes/mofumofuDaisakusen/MofumofuDaisakusenGame.qml
        modes/mofumofuDaisakusen/MofumofuDaisakusenMode.qml
        modes/walk/WalkBackground.qml
        modes/walk/WalkMode.qml
        modes/walk/WalkPet.qml
        services/DateService.js
        content/ContentProvider.js
        content/AnniversaryProvider.js
        content/data/anniversaries.js
    RESOURCES
        assets/quail.png
        assets/prejump.png
        assets/jump.png
        assets/apple.png
        assets/aoringo.png
        assets/step.png
        assets/watch.png
        assets/walk_background.png
        assets/speak1.png
        assets/speak2.png
        assets/hand.png
        assets/cought.png
        assets/share.svg
        assets/fonts/NotoSansJP-Variable.ttf
        assets/fonts/OFL.txt
        assets/favicon.ico
)

target_include_directories(appdesktopPet PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/services")

if(WIN32 AND NOT EMSCRIPTEN)
    target_sources(appdesktopPet PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/app_icon.rc")
endif()

# Qt for iOS sets MACOSX_BUNDLE_GUI_IDENTIFIER automatically since Qt 6.1.
# If you are developing for iOS or macOS you should consider setting an
# explicit, fixed bundle identifier manually though.
set_target_properties(appdesktopPet PROPERTIES
#    MACOSX_BUNDLE_GUI_IDENTIFIER com.example.appdesktopPet
    MACOSX_BUNDLE_BUNDLE_VERSION ${PROJECT_VERSION}
    MACOSX_BUNDLE_SHORT_VERSION_STRING ${PROJECT_VERSION_MAJOR}.${PROJECT_VERSION_MINOR}
    MACOSX_BUNDLE TRUE
    WIN32_EXECUTABLE TRUE
)

target_link_libraries(appdesktopPet
    PRIVATE Qt6::Quick
)

install(TARGETS appdesktopPet
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

if(EMSCRIPTEN AND CMAKE_HOST_WIN32)
    get_filename_component(WEB_PUBLISH_DIRECTORY "${CMAKE_CURRENT_LIST_DIR}/../docs" ABSOLUTE)

    add_custom_target(publishWebAssembly ALL
        COMMAND powershell.exe
            -NoProfile
            -ExecutionPolicy Bypass
            -File "${CMAKE_CURRENT_LIST_DIR}/../deploy.ps1"
            -BuildDirectory "$<TARGET_FILE_DIR:appdesktopPet>"
            -PublishDirectory "${WEB_PUBLISH_DIRECTORY}"
            -Configuration "$<CONFIG>"
        COMMENT "Publishing WebAssembly files to ${WEB_PUBLISH_DIRECTORY}"
        VERBATIM
    )
    add_dependencies(publishWebAssembly appdesktopPet)
endif()
