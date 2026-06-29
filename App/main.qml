import QtQuick 2.0
// qmlimportscanner bug on iOS
import QtQuick.Controls 1.4

import Qak 1.0
// QtFirebase is only needed for Android/iOS (Analytics + AdMob)
// For desktop builds, we use stub components defined below
// import QtFirebase 1.0

import "qml"

Application {
    id: application
    title: qsTr('Dead Ascend (%1x%2)').arg(width).arg(height)

    visible: false

    width: 1100/1.2
    height: 660/1.2

    color: "black"

    Store {
        id: store
        name: "window"
        property alias px: application.x
        property alias py: application.y
        property alias w: application.width
        property alias h: application.height
        property alias screenMode: application.screenMode
    }

    Component.onDestruction: store.save()

    Component.onCompleted: {
        store.load()
        application.screenMode = Qak.platform.isMobile ? 'full' : 'windowed'

        if(App.dbg) {
            application.visible = true
            launcher.visible = true
            back.opacity = 0
        } else {
            if(Qak.platform.isDesktop) {
                application.visible = true
                back.opacity = 1
            } else
                startTimer.start()
        }
    }

    Loader {
        id: launcher
        visible: false
        anchors { fill: parent }
        sourceComponent: coreComponent
        focus: true
    }

    Component {
        id: coreComponent
        Core {
            anchors { fill: parent }
        }
    }

    View {
        id: view
        visible: back.opacity > 0

        anchors { fill: parent }

        mattes: true
        mattesColor: "black"

        viewport.fillMode: Image.PreserveAspectFit
        viewport.width: 1100
        viewport.height: 660

        Item {
            id: back
            anchors { fill: parent }
            //color: "white"

            opacity: 0.99

            Behavior on opacity {
                NumberAnimation { duration: 1500 }
            }

            Image {
                id: publisherImage
                width: parent.width * 0.8
                fillMode: Image.PreserveAspectFit
                anchors.centerIn: parent
                source: back.opacity > 0 ? App.getAsset('publisher.png') : ''

                Behavior on opacity {
                    NumberAnimation { duration: 500 }
                }
            }

            Image {
                id: studioImage
                opacity: 0
                width: parent.width * 0.8
                fillMode: Image.PreserveAspectFit
                anchors.centerIn: parent
                source: back.opacity > 0 ? App.getAsset('studio.png') : ''

                Behavior on opacity {
                    NumberAnimation { duration: 1000 }
                }
            }

            Timer {
                id: crossFadeTimer
                running: back.opacity == 1
                interval: 1000
                onTriggered: {
                    publisherImage.opacity = 0
                    studioImage.opacity = 1
                }
            }

        }

    }

    Timer {
        id: launchTimer
        running: false
        interval: 2000
        repeat: true
        onTriggered: {

            if(launcher.status === Loader.Ready) {
                launcher.visible = true
                back.opacity = 0
                running = false
            }
        }
    }

    Timer {
        id: blackGrainTimer
        running: back.opacity == 1
        interval: 3500
        onTriggered: {
            studioImage.opacity = 0
            launchTimer.start()
        }
    }

    Timer {
        id: startTimer
        interval: 2000
        onTriggered: {
            application.visible = true
            back.opacity = 1
        }
    }

    Timer {
        id: bannerRetryTimer
        interval: 45000
        property int reloads: 0
        onTriggered: {
            if(reloads < 50) {
                banner.load()
                reloads++
            } else
                App.info('Giving up banner ad reload')
        }
    }

    Timer {
        id: interstitialRetryTimer
        interval: 45000
        property int reloads: 0
        onTriggered: {
            if(reloads < 50) {
                interstitial.load()
                reloads++
            } else
                App.info('Giving up interstitial reload')
        }
    }

    // QtFirebase stub components for desktop builds
    // Real QtFirebase is only used on Android/iOS
    property alias analytics: analytics
    property alias banner: banner
    property alias interstitial: interstitial

    // Stub AdMob (does nothing on desktop)
    Item {
        id: admobStub
        property string appId: ""
        property var testDevices: []
    }

    // Stub AdMobBanner
    Item {
        id: banner
        property string adUnitId: ""
        property bool loaded: false
        property bool ready: false
        property var request: null
        property int width: 320
        property int height: 50
        function load() { }
        function moveTo(position) { }
        // onError not available in stub - handled by real QtFirebase on mobile
    }

    // Stub AdMobInterstitial
    Item {
        id: interstitial
        property string adUnitId: ""
        property bool ready: false
        property var request: null
        function load() { }
        // onClosed/onError not available in stub - handled by real QtFirebase on mobile
    }

    // Stub Analytics
    Item {
        id: analytics
        property bool enabled: true
        property int minimumSessionDuration: 5000
        property int sessionTimeout: 10000
        function logEvent(category, action, label) { }
        Component.onCompleted: {
            App.event.sub('game/object/clicked',function(e){
                analytics.logEvent('Object','Click',e.name)
                analytics.logEvent('Object','Click_'+e.name)
                analytics.logEvent('Object','Click_'+e.name+'_at_'+e.at)
                if(e.at === 'inventory')
                    analytics.logEvent('Object','Inventory_click',e.name)
                else
                    analytics.logEvent('Object','Other_click',e.name)
            })
        }
    }


}
