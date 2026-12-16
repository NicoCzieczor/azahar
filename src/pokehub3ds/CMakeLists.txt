# PokéHub 3DS – eigener Code im Azahar-Fork (GPL-3.0). Azahar-Dateien bekommen nur Andockstellen (Kommentar „PokéHub“).
#
# pokehub3ds     ohne Qt: Andocken an den Emu-Thread (RegisterWork), Spielspeicher lesen, RAM-Dumps → auch für Android
# pokehub3ds_qt  Windows-Oberfläche: Menü „PokéHub“, Log-Datei; gelinkt von citra_qt
#
# nuzlocke_core kommt als Kopie aus dem melonDS-Fork (src/nuzlocke, scripts/sync-core-azahar.sh dort).

add_library(pokehub3ds STATIC
    pokehub3ds.cpp
    pokehub3ds.h
)
# Kernel-Header von Azahar binden Boost (Serialisierung) ein; citra_core gibt Boost nicht weiter
target_link_libraries(pokehub3ds PUBLIC citra_core nuzlocke_core PRIVATE Boost::boost)

if (ENABLE_QT)
    find_package(Qt6 REQUIRED COMPONENTS Qml Quick Network WebSockets)
    qt_add_resources(POKEHUB3DS_RESOURCES pokehub3ds.qrc)
    qt_add_resources(POKEHUB3DS_UI_RESOURCES ../nuzlocke/desktop/pokehub_ui.qrc)
    add_library(pokehub3ds_qt STATIC
        pokehub3ds_qt.cpp
        pokehub3ds_qt.h
        ../nuzlocke/desktop/PokeHubHost.h
        ../nuzlocke/desktop/PokeHubPanel.h
        ../nuzlocke/desktop/PokeHubPanel.cpp
        ../nuzlocke/desktop/PokeHubBridge.h
        ../nuzlocke/desktop/PokeHubBridge.cpp
        ../nuzlocke/desktop/PokeHubDuo.h
        ../nuzlocke/desktop/PokeHubDuo.cpp
        ../nuzlocke/desktop/PokeHubJson.h
        ../nuzlocke/desktop/PokeHubJson.cpp
        ../nuzlocke/desktop/PokeHubNet.h
        ../nuzlocke/desktop/PokeHubNet.cpp
        ${POKEHUB3DS_RESOURCES}
        ${POKEHUB3DS_UI_RESOURCES}
    )
    set_target_properties(pokehub3ds_qt PROPERTIES AUTOMOC ON)
    target_link_libraries(pokehub3ds_qt PUBLIC pokehub3ds Qt6::Widgets PRIVATE Qt6::Qml Qt6::Quick Qt6::Network Qt6::WebSockets)
endif()
