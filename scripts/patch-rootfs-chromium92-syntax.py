#!/usr/bin/env python3
"""Make the pinned dsh frontend runnable on Chromium 92 (Huawei WebView 12).

- Replace ES2022 class static blocks in the main Vite bundle.
- Add AbortSignal.throwIfAborted to browser plugin clients that use it.

This is intentionally narrow: DSHD pins dsh 0.2.2-rc.1 and validates the
resulting frontend on the physical Huawei WebView.
"""
from __future__ import annotations
import sys
from pathlib import Path

SHIM = (
    'if (typeof AbortSignal !== "undefined" && !AbortSignal.prototype.throwIfAborted) '
    '{ Object.defineProperty(AbortSignal.prototype, "throwIfAborted", '
    '{ configurable: true, writable: true, value: function () '
    '{ if (this.aborted) throw this.reason; } }); }\n'
)
SHIM_MARKER = '!AbortSignal.prototype.throwIfAborted'

REPLACEMENTS = {
    'static{for(const t of["error","info","warn","debug"])G8.prototype[t]=function(...r){return this()[t](...r)}}':
    'static __cortexInit=(()=>{for(const t of["error","info","warn","debug"])G8.prototype[t]=function(...r){return this()[t](...r)}})();',
    'static{Hs.is[Symbol.toPrimitive]=()=>Symbol.for("cordis.is"),Hs.prototype[Hs.is]=!0}':
    'static __cortexInit=(()=>{Hs.is[Symbol.toPrimitive]=()=>Symbol.for("cordis.is"),Hs.prototype[Hs.is]=!0})();',
}

def patch_frontend(rootfs: Path) -> None:
    frontend = rootfs / 'opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/@deepseek-ai/dsh-web-frontend/dist'
    for js in frontend.rglob('*.js'):
        text = js.read_text(errors='ignore')
        changed = False
        for old, new in REPLACEMENTS.items():
            if old in text:
                text = text.replace(old, new)
                changed = True
        if changed:
            js.write_text(text)
            print('patched legacy static block:', js)

def patch_clients(rootfs: Path) -> None:
    modules = rootfs / 'opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules'
    for js in modules.glob('@deepseek-ai/**/lib/client.browser.js'):
        try:
            text = js.read_text()
        except OSError:
            continue
        if 'throwIfAborted' not in text or SHIM_MARKER in text:
            continue
        js.write_text(SHIM + text)
        print('patched AbortSignal shim:', js)


def patch_welcome_notice(rootfs: Path) -> None:
    js = (rootfs / 'opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/'
          '@deepseek-ai/dsh-client-ui-settings-models/lib/client.js')
    if not js.is_file():
        return
    text = js.read_text()
    text = text.replace('function WelcomeNotice(props) { return null;', 'function WelcomeNotice(props) {', 1)
    old = 'const acknowledge = async () => {\n\t\t\t\tif (await controller.acknowledge()) finish();\n\t\t\t};'
    new_block = ('const acknowledge = async () => {\n'
                 '\t\t\t\tlet acknowledged = false;\n'
                 '\t\t\t\ttry {\n'
                 '\t\t\t\t\tacknowledged = await Promise.race([controller.acknowledge(), new Promise((resolve) => setTimeout(() => resolve(false), 5000))]);\n'
                 '\t\t\t\t} catch (error) {\n'
                 '\t\t\t\t\tconsole.warn("welcome notice acknowledgement failed", error);\n'
                 '\t\t\t\t}\n'
                 '\t\t\t\tfinish();\n'
                 '\t\t\t};')
    if old in text:
        text = text.replace(old, new_block, 1)
        js.write_text(text)
        print('patched welcome notice acknowledgement:', js)


def patch_renderer_scope(rootfs: Path) -> None:
    js = (rootfs / 'opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/'
          '@deepseek-ai/dsh-client-ui-renderer/lib/client.js')
    if not js.is_file():
        return
    text = js.read_text()
    old = 'if (adapter === void 0) throw new SlotAssemblyError(`scope \'${scope}\' rendered without an installed adapter`);'
    new = 'if (adapter === void 0) return null;'
    if old in text:
        js.write_text(text.replace(old, new, 1))
        print('patched renderer missing-scope fallback:', js)


def patch_speech_node(rootfs: Path) -> None:
    js = (rootfs / 'opt/node24/lib/node_modules/@deepseek-ai/dsh/node_modules/'
          '@deepseek-ai/dsh-experimental-speech-to-text-sensevoice/lib/index.js')
    if not js.is_file():
        return
    text = js.read_text()
    old = '\t\t\t\t\tprocess.execPath,\n'
    new = '\t\t\t\t\t(process.env.DSHD_NODE || process.execPath),\n'
    if old in text:
        js.write_text(text.replace(old, new, 1))
        print('patched speech worker node path:', js)

def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit('usage: patch-rootfs-chromium92-syntax.py <rootfs-dir>')
    rootfs = Path(sys.argv[1])
    patch_frontend(rootfs)
    patch_clients(rootfs)
    patch_welcome_notice(rootfs)
    patch_renderer_scope(rootfs)
    patch_speech_node(rootfs)

if __name__ == '__main__':
    main()
