/****************************************************************************
 *
 * (c) 2009-2020 QGROUNDCONTROL PROJECT <http://www.qgroundcontrol.org>
 *
 * QGroundControl is licensed according to the terms in the file
 * COPYING.md in the root of the source code directory.
 *
 ****************************************************************************/


import QtQuick
import QtQuick.Controls

import QGroundControl
import QGroundControl.FlightDisplay
import QGroundControl.FlightMap

import QGroundControl.Controls
import QtQuick.Window




Item {
    id:     root
    clip:   true

    property bool useSmallFont: true

    property double _ar:                QGroundControl.videoManager.gstreamerEnabled
                                            ? QGroundControl.videoManager.videoSize.width / QGroundControl.videoManager.videoSize.height
                                            : QGroundControl.videoManager.aspectRatio
    property bool   _showGrid:          QGroundControl.settingsManager.videoSettings.gridLines.rawValue
    property var    _dynamicCameras:    globals.activeVehicle ? globals.activeVehicle.cameraManager : null
    property bool   _connected:         globals.activeVehicle ? !globals.activeVehicle.communicationLost : false
    property int    _curCameraIndex:    _dynamicCameras ? _dynamicCameras.currentCamera : 0
    property bool   _isCamera:          _dynamicCameras ? _dynamicCameras.cameras.count > 0 : false
    property var    _camera:            _isCamera ? _dynamicCameras.cameras.get(_curCameraIndex) : null
    property bool   _hasZoom:           _camera && _camera.hasZoom
    property int    _fitMode:           QGroundControl.settingsManager.videoSettings.videoFit.rawValue

    property bool   _isMode_FIT_WIDTH:  _fitMode === 0
    property bool   _isMode_FIT_HEIGHT: _fitMode === 1
    property bool   _isMode_FILL:       _fitMode === 2
    property bool   _isMode_NO_CROP:    _fitMode === 3

    function getWidth() {
        return videoBackground.getWidth()
    }
    function getHeight() {
        return videoBackground.getHeight()
    }

    property double _thermalHeightFactor: 0.85 //-- TODO

        Image {
            id:             noVideo
            anchors.fill:   parent
            source:         "/res/NoVideoBackground.jpg"
            fillMode:       Image.PreserveAspectCrop
            visible:        !(QGroundControl.videoManager.decoding)

            Rectangle {
                anchors.centerIn:   parent
                width:              noVideoLabel.contentWidth + ScreenTools.defaultFontPixelHeight
                height:             noVideoLabel.contentHeight + ScreenTools.defaultFontPixelHeight
                radius:             ScreenTools.defaultFontPixelWidth / 2
                color:              "black"
                opacity:            0.5
            }

            QGCLabel {
                id:                 noVideoLabel
                text:               QGroundControl.settingsManager.videoSettings.streamEnabled.rawValue ? qsTr("WAITING FOR VIDEO") : qsTr("VIDEO DISABLED")
                font.bold:          true
                color:              "white"
                font.pointSize:     useSmallFont ? ScreenTools.smallFontPointSize : ScreenTools.largeFontPointSize
                anchors.centerIn:   parent
            }
        }

    Rectangle {
        id:             videoBackground
        anchors.fill:   parent
        color:          "black"
        visible:        QGroundControl.videoManager.decoding
        function getWidth() {
            if(_ar != 0.0){
                if(_isMode_FIT_HEIGHT 
                        || (_isMode_FILL && (root.width/root.height < _ar))
                        || (_isMode_NO_CROP && (root.width/root.height > _ar))){
                    // This return value has different implications depending on the mode
                    // For FIT_HEIGHT and FILL
                    //    makes so the video width will be larger than (or equal to) the screen width
                    // For NO_CROP Mode
                    //    makes so the video width will be smaller than (or equal to) the screen width
                    return root.height * _ar
                }
            }
            return root.width
        }
        function getHeight() {
            if(_ar != 0.0){
                if(_isMode_FIT_WIDTH 
                        || (_isMode_FILL && (root.width/root.height > _ar)) 
                        || (_isMode_NO_CROP && (root.width/root.height < _ar))){
                    // This return value has different implications depending on the mode
                    // For FIT_WIDTH and FILL
                    //    makes so the video height will be larger than (or equal to) the screen height
                    // For NO_CROP Mode
                    //    makes so the video height will be smaller than (or equal to) the screen height
                    return root.width * (1 / _ar)
                }
            }
            return root.height
        }
        Component {
            id: videoBackgroundComponent
            QGCVideoBackground {
                id:             videoContent
                objectName:     "videoContent"

                Connections {
                    target: QGroundControl.videoManager
                    function onImageFileChanged(filename) {
                        videoContent.grabToImage(function(result) {
                            if (!result.saveToFile(filename)) {
                                console.error('Error capturing video frame');
                            }
                        });
                    }
                }

                Rectangle {
                    color:  Qt.rgba(1,1,1,0.5)
                    height: parent.height
                    width:  1
                    x:      parent.width * 0.33
                    visible: _showGrid && !QGroundControl.videoManager.fullScreen
                }
                Rectangle {
                    color:  Qt.rgba(1,1,1,0.5)
                    height: parent.height
                    width:  1
                    x:      parent.width * 0.66
                    visible: _showGrid && !QGroundControl.videoManager.fullScreen
                }
                Rectangle {
                    color:  Qt.rgba(1,1,1,0.5)
                    width:  parent.width
                    height: 1
                    y:      parent.height * 0.33
                    visible: _showGrid && !QGroundControl.videoManager.fullScreen
                }
                Rectangle {
                    color:  Qt.rgba(1,1,1,0.5)
                    width:  parent.width
                    height: 1
                    y:      parent.height * 0.66
                    visible: _showGrid && !QGroundControl.videoManager.fullScreen
                }
            }
        }
        Loader {
            // GStreamer is causing crashes on Lenovo laptop OpenGL Intel drivers. In order to workaround this
            // we don't load a QGCVideoBackground object when video is disabled. This prevents any video rendering
            // code from running. Hence the Loader to completely remove it.
            height:             parent.getHeight()
            width:              parent.getWidth()
            anchors.centerIn:   parent
            visible:            QGroundControl.videoManager.decoding
            sourceComponent:    videoBackgroundComponent

            property bool videoDisabled: QGroundControl.settingsManager.videoSettings.videoSource.rawValue === QGroundControl.settingsManager.videoSettings.disabledVideoSource
        }

        //-- Thermal Image
        Item {
            id:                 thermalItem
            width:              height * QGroundControl.videoManager.thermalAspectRatio
            height:             _camera ? (_camera.thermalMode === MavlinkCameraControl.THERMAL_FULL ? parent.height : (_camera.thermalMode === MavlinkCameraControl.THERMAL_PIP ? ScreenTools.defaultFontPixelHeight * 12 : parent.height * _thermalHeightFactor)) : 0
            anchors.centerIn:   parent
            visible:            QGroundControl.videoManager.hasThermal && _camera.thermalMode !== MavlinkCameraControl.THERMAL_OFF
            function pipOrNot() {
                if(_camera) {
                    if(_camera.thermalMode === MavlinkCameraControl.THERMAL_PIP) {
                        anchors.centerIn    = undefined
                        anchors.top         = parent.top
                        anchors.topMargin   = mainWindow.header.height + (ScreenTools.defaultFontPixelHeight * 0.5)
                        anchors.left        = parent.left
                        anchors.leftMargin  = ScreenTools.defaultFontPixelWidth * 12
                    } else {
                        anchors.top         = undefined
                        anchors.topMargin   = undefined
                        anchors.left        = undefined
                        anchors.leftMargin  = undefined
                        anchors.centerIn    = parent
                    }
                }
            }
            Connections {
                target:                 _camera
                function onThermalModeChanged() { thermalItem.pipOrNot() }
            }
            onVisibleChanged: {
                thermalItem.pipOrNot()
            }
            QGCVideoBackground {
                id:             thermalVideo
                objectName:     "thermalVideo"
                anchors.fill:   parent
                opacity:        _camera ? (_camera.thermalMode === MavlinkCameraControl.THERMAL_BLEND ? _camera.thermalOpacity / 100 : 1.0) : 0
            }
        }
        //-- Zoom
        PinchArea {
            id:             pinchZoom
            enabled:        _hasZoom
            anchors.fill:   parent
            onPinchStarted: pinchZoom.zoom = 0
            onPinchUpdated: {
                if(_hasZoom) {
                    var z = 0
                    if(pinch.scale < 1) {
                        z = Math.round(pinch.scale * -10)
                    } else {
                        z = Math.round(pinch.scale)
                    }
                    if(pinchZoom.zoom != z) {
                        _camera.stepZoom(z)
                    }
                }
            }
            property int zoom: 0
        }
    }

    // ===== [ВНЕШНИЕ ВИДЕО ОКНА] ===========================================
    // Окно #2
    Window {
        id: extVideoWin2
        width: 960
        height: 540
        visible: false
        title: "External Video #2"

        QGCVideoBackground {
            id: extVideoItem2
            objectName: "extVideo2"      // ВАЖНО: совпадает с именем приёмника в C++ (extEnsureReceiver/bind)
            anchors.fill: parent
            focus: true
        }

        Component.onCompleted: {
            // Создаём приёмник, и привязываем виджет
            QGroundControl.videoManager.extEnsureReceiver("extVideo2")
            QGroundControl.videoManager.extBindWidget("extVideo2", extVideoItem2)
        }
    }

    // Окно #3
    Window {
        id: extVideoWin3
        width: 960
        height: 540
        visible: false
        title: "External Video #3"

        QGCVideoBackground {
            id: extVideoItem3
            objectName: "extVideo3"
            anchors.fill: parent
            focus: true
        }

        Component.onCompleted: {
            QGroundControl.videoManager.extEnsureReceiver("extVideo3")
            QGroundControl.videoManager.extBindWidget("extVideo3", extVideoItem3)
        }
    }

    // ===== [КНОПКА ДЛЯ ВЫЗОВА ПАНЕЛИ] =====================================
    // Маленькая кнопка в углу, открывает попап с формами
    Button {
        id: openExtPanelBtn
        text: "\u25A1 Video"
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 12
        z: 1000000
        focus: false
        onClicked: extPanel.open()
    }

    // ===== [ПОПАП-ПАНЕЛЬ УПРАВЛЕНИЯ ВНЕШНИМИ ПОТОКАМИ] =====================
    Popup {
        id: extPanel
        modal: true                 // <--- чтобы клики точно не съедались картой/PinchArea
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        x: 16
        y: parent.height - implicitHeight - 16
        z: 1000001
        padding: 12

        background: Rectangle {
            radius: 8
            color: "#1e1e1e"
            opacity: 0.95
            border.color: "#444"
        }

        Column {
            spacing: 10

            Label { text: "External streams"; color: "white"; font.bold: true }

            // --- Управление потоком #2 ---
            Row {
                spacing: 8
                TextField {
                    id: uri2
                    width: 420
                    placeholderText: "URI/путь для #2 (rtsp://, udp://, file:///...)"
                    selectByMouse: true
                    focus: true
                }
                Button {
                    text: "Open #2"
                    onClicked: {
                        // Нормализация пути делается в C++ (extSetUri)
                        if (uri2.text.length === 0) return;
                        QGroundControl.videoManager.extSetUri("extVideo2", uri2.text)
                        extVideoWin2.visible = true
                        // RTSP timeout, например 5 сек (настраиваемый)
                        QGroundControl.videoManager.extStart("extVideo2", 5)
                    }
                }
                Button {
                    text: "Stop #2"
                    onClicked: QGroundControl.videoManager.extStop("extVideo2")
                }
                Button {
                    text: "Hide #2"
                    onClicked: extVideoWin2.visible = false
                }
            }

            // --- Управление потоком #3 ---
            Row {
                spacing: 8
                TextField {
                    id: uri3
                    width: 420
                    placeholderText: "URI/путь для #3 (rtsp://, udp://, file:///...)"
                    selectByMouse: true
                }
                Button {
                    text: "Open #3"
                    onClicked: {
                        if (uri3.text.length === 0) return;
                        QGroundControl.videoManager.extSetUri("extVideo3", uri3.text)
                        extVideoWin3.visible = true
                        QGroundControl.videoManager.extStart("extVideo3", 5)
                    }
                }
                Button {
                    text: "Stop #3"
                    onClicked: QGroundControl.videoManager.extStop("extVideo3")
                }
                Button {
                    text: "Hide #3"
                    onClicked: extVideoWin3.visible = false
                }
            }

            // Подсказки
            Text {
                text: "Примеры:  rtsp://10.0.0.5:8554/stream   |   udp://0.0.0.0:5600   |   file:///C:/video/test.mp4"
                color: "#bbb"
                wrapMode: Text.Wrap
                width: 720
            }
        }
    }


}
