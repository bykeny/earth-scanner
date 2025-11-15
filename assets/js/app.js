// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//
// If you have dependencies that try to import CSS, esbuild will generate a separate `app.css` file.
// To load it, simply add a second `<link>` to your `root.html.heex` file.

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import {Socket} from "phoenix"
import {LiveSocket} from "phoenix_live_view"
import {hooks as colocatedHooks} from "phoenix-colocated/earthscanner"
import topbar from "../vendor/topbar"

const csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
const liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: 2500,
  params: {_csrf_token: csrfToken},
  hooks: {...colocatedHooks},
})

// Show progress bar on live navigation and form submits
topbar.config({barColors: {0: "#29d"}, shadowColor: "rgba(0, 0, 0, .3)"})
window.addEventListener("phx:page-loading-start", _info => topbar.show(300))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

// The lines below enable quality of life phoenix_live_reload
// development features:
//
//     1. stream server logs to the browser console
//     2. click on elements to jump to their definitions in your code editor
//
if (process.env.NODE_ENV === "development") {
  window.addEventListener("phx:live_reload:attached", ({detail: reloader}) => {
    // Enable server log streaming to client.
    // Disable with reloader.disableServerLogs()
    reloader.enableServerLogs()

    // Open configured PLUG_EDITOR at file:line of the clicked element's HEEx component
    //
    //   * click with "c" key pressed to open at caller location
    //   * click with "d" key pressed to open at function component definition location
    let keyDown
    window.addEventListener("keydown", e => keyDown = e.key)
    window.addEventListener("keyup", e => keyDown = null)
    window.addEventListener("click", e => {
      if(keyDown === "c"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtCaller(e.target)
      } else if(keyDown === "d"){
        e.preventDefault()
        e.stopImmediatePropagation()
        reloader.openEditorAtDef(e.target)
      }
    }, true)

    window.liveReloader = reloader
  })
}

// Mobile menu toggle + close on outside click
window.toggleMobileMenu = function() {
  const navLinks = document.getElementById("nav-links");
  const hamburger = document.querySelector(".hamburger");

  if (!navLinks || !hamburger) return;

  // Toggle state
  const isOpen = navLinks.classList.contains("show");
  navLinks.classList.toggle("show", !isOpen);
  hamburger.classList.toggle("active", !isOpen);

  // Close on outside click
  if (!isOpen) {
    document.addEventListener("click", function handleOutsideClick(event) {
      const isClickInside = navLinks.contains(event.target) || hamburger.contains(event.target);
      if (!isClickInside) {
        navLinks.classList.remove("show");
        hamburger.classList.remove("active");
        document.removeEventListener("click", handleOutsideClick); // Clean up
      }
    });
  }
};

// Close menu when clicking outside
function handleOutsideClick(event) {
  const navLinks = document.getElementById("nav-links");
  const hamburger = document.querySelector(".hamburger");
  if (navLinks && hamburger) {
    const isClickInside = navLinks.contains(event.target) || hamburger.contains(event.target);
    if (!isClickInside) {
      navLinks.classList.remove("show");
      hamburger.classList.remove("active");
    }
  }
}

// Delete Modal Functions
let currentTripId = null;

window.openDeleteModal = function(tripId, tripName) {
  currentTripId = tripId;
  const modal = document.getElementById('delete-modal');
  const modalTitle = document.getElementById('modal-title');
  const modalMessage = document.getElementById('modal-message');

  modalTitle.textContent = `Delete Trip: ${tripName}`;
  modalMessage.textContent = `Are you sure you want to delete the trip "${tripName}"? This action cannot be undone and will remove all associated data.`;

  modal.classList.remove('hidden');
  document.body.style.overflow = 'hidden';
};

window.closeDeleteModal = function() {
  const modal = document.getElementById('delete-modal');
  modal.classList.add('hidden');
  document.body.style.overflow = 'auto';
  currentTripId = null;
};

window.confirmDelete = function() {
  if (currentTripId) {
    const form = document.getElementById(`delete-form-${currentTripId}`);
    if (form) {
      form.submit();
    }
  }
  closeDeleteModal();
};

// Event listeners for modal buttons
document.addEventListener('DOMContentLoaded', function() {
  const cancelButton = document.getElementById('cancel-delete');
  const confirmButton = document.getElementById('confirm-delete');
  const modal = document.getElementById('delete-modal');

  if (cancelButton) {
    cancelButton.addEventListener('click', closeDeleteModal);
  }

  if (confirmButton) {
    confirmButton.addEventListener('click', confirmDelete);
  }

  // Close modal when clicking outside
  if (modal) {
    modal.addEventListener('click', function(event) {
      if (event.target === modal) {
        closeDeleteModal();
      }
    });
  }

  // Close modal on Escape key
  document.addEventListener('keydown', function(event) {
    if (event.key === 'Escape' && !modal.classList.contains('hidden')) {
      closeDeleteModal();
    }
  });
});
