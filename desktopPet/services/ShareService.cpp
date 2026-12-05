#include "ShareService.h"

#include <QByteArray>
#include <QClipboard>
#include <QGuiApplication>
#include <QMetaObject>
#include <QString>

#ifdef __EMSCRIPTEN__
#include <emscripten.h>
#endif

namespace {
ShareService *activeShareService = nullptr;
}

ShareService::ShareService(QObject *parent)
    : QObject(parent)
{
    activeShareService = this;
}

ShareService::~ShareService()
{
    if (activeShareService == this)
        activeShareService = nullptr;
}

void ShareService::reportCopyResult(bool succeeded)
{
    if (succeeded)
        emit copySucceeded();
    else
        emit copyFailed();
}

#ifdef __EMSCRIPTEN__
extern "C" {
EMSCRIPTEN_KEEPALIVE void desktopPetClipboardCopyResult(int succeeded)
{
    ShareService *service = activeShareService;
    if (!service)
        return;

    QMetaObject::invokeMethod(
        service,
        [service, succeeded]() { service->reportCopyResult(succeeded != 0); },
        Qt::QueuedConnection);
}
}
#endif

void ShareService::shareScore(int score)
{
    const QString congratulation = score >= 1000 ? QStringLiteral(" 御吉兆！") : QString();
    const QString shareText = QStringLiteral(
                                  "もふもふ大作戦で【%1点】を記録したよ！%2 "
                                  "https://kakuseiflowey.github.io/desktopPet/")
                                  .arg(score)
                                  .arg(congratulation);

#ifdef __EMSCRIPTEN__
    const QByteArray utf8Text = shareText.toUtf8();
    EM_ASM({
        const text = UTF8ToString($0);
        const reportCopyResult = succeeded => {
            Module._desktopPetClipboardCopyResult(succeeded ? 1 : 0);
        };

        const copyToClipboard = async () => {
            try {
                if (navigator.clipboard && navigator.clipboard.writeText) {
                    await navigator.clipboard.writeText(text);
                    reportCopyResult(true);
                    return;
                }
            } catch (error) {
                console.warn("Clipboard API failed; trying the legacy copy method.", error);
            }

            const textArea = document.createElement("textarea");
            textArea.value = text;
            textArea.setAttribute("readonly", "");
            textArea.style.position = "fixed";
            textArea.style.left = "-9999px";
            document.body.appendChild(textArea);
            textArea.select();

            let copied = false;
            try {
                copied = document.execCommand("copy");
            } catch (error) {
                console.error("Failed to copy the score share text.", error);
            } finally {
                textArea.remove();
            }

            if (copied) {
                reportCopyResult(true);
            } else {
                console.error("Failed to copy the score share text.");
                reportCopyResult(false);
            }
        };

        copyToClipboard();
    }, utf8Text.constData());
#else
    QClipboard *clipboard = QGuiApplication::clipboard();
    clipboard->setText(shareText);
    reportCopyResult(clipboard->text() == shareText);
#endif
}
