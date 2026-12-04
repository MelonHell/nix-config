pragma Singleton
import QtQml
import qs.i18n.catalogs
import qs.settings

QtObject {
    readonly property var catalogs: ({ ru: Russian, en: English })
    readonly property list<string> languages: Object.keys(catalogs)
    readonly property string language: languages.includes(ShellPreferences.language) ? ShellPreferences.language : "ru"
    readonly property QtObject strings: catalogs[language]

    function selectLanguage(code: string) {
        if (languages.includes(code)) {
            ShellPreferences.language = code
            ShellPreferences.sync()
        }
    }

    onLanguageChanged: Qt.uiLanguage = language
    Component.onCompleted: Qt.uiLanguage = language
}
