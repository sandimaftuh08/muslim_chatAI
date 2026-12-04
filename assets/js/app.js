import "phoenix_html"
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/muslim_chat"
import topbar from "../vendor/topbar"

const Hooks = {
  CopyToClipboard: {
    mounted() {
      this.el.addEventListener("click", async () => {
        const targetId = this.el.dataset.copyTarget
        const directText = this.el.dataset.copyText
        let text = directText || ""

        if (!text && targetId) {
          const targetEl = document.getElementById(targetId)
          if (targetEl) text = targetEl.innerText || targetEl.textContent || ""
        }

        if (!text.trim()) return

        try {
          await navigator.clipboard.writeText(text.trim())
          const original = this.el.dataset.originalLabel || this.el.innerHTML
          this.el.dataset.originalLabel = original
          const feedback = this.el.dataset.copiedLabel || "Tersalin!"
          this.el.textContent = feedback
          setTimeout(() => {
            if (this.el) this.el.innerHTML = original
          }, 1600)
        } catch (_err) {
          // Fallback silent if clipboard blocked
        }
      })
    }
  },

  ChatAutoScroll: {
    mounted() {
      this.scrollToBottom()
      this.observer = new MutationObserver(() => this.scrollToBottom())
      this.observer.observe(this.el, {childList: true, subtree: true})
    },
    updated() {
      this.scrollToBottom()
    },
    destroyed() {
      if (this.observer) this.observer.disconnect()
    },
    scrollToBottom() {
      this.el.scrollTop = this.el.scrollHeight
    }
  },

  ChatComposer: {
    mounted() {
      this.handleKeydown = (e) => {
        if (e.key === "Enter" && !e.shiftKey) {
          e.preventDefault()
          const form = this.el.closest("form")
          if (form && this.el.value.trim().length > 0) {
            form.dispatchEvent(new Event("submit", {bubbles: true, cancelable: true}))
          }
        }
      }
      this.el.addEventListener("keydown", this.handleKeydown)

      this.handleEvent("clear-chat-input", () => {
        this.el.value = ""
        this.el.style.height = "auto"
      })

      this.handleEvent("fill-chat-input", ({text}) => {
        this.el.value = text || ""
        this.el.focus()
      })
    },
    destroyed() {
      this.el.removeEventListener("keydown", this.handleKeydown)
    }
  }
}

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks, ...Hooks},
})

topbar.config({barColors: {0: "#087A50"}, shadowColor: "rgba(8, 45, 35, .35)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

liveSocket.connect()
window.liveSocket = liveSocket

if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    reloader.enableServerLogs()
    window.liveReloader = reloader
  })
}
