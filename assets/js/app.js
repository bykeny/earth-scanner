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

// Listen for badge update events from LiveView
window.addEventListener("phx:update-badge", (event) => {
  const badge = document.getElementById('notification-badge');
  if (!badge) return;
  
  const count = event.detail.count;
  if (count > 0) {
    badge.textContent = count > 99 ? '99+' : count;
    badge.style.display = 'flex';
  } else {
    badge.style.display = 'none';
  }
});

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

// Notification Dropdown Functions
window.toggleNotificationDropdown = function() {
  const dropdown = document.getElementById('notification-dropdown');
  if (!dropdown) return;

  const isHidden = dropdown.classList.contains('hidden');
  
  if (isHidden) {
    dropdown.classList.remove('hidden');
    
    // Close dropdown when clicking outside
    setTimeout(() => {
      document.addEventListener('click', handleNotificationOutsideClick);
    }, 0);
  } else {
    dropdown.classList.add('hidden');
    document.removeEventListener('click', handleNotificationOutsideClick);
  }
};

function handleNotificationOutsideClick(event) {
  const dropdown = document.getElementById('notification-dropdown');
  const bellButton = document.getElementById('notification-bell-button');
  const notificationContainer = dropdown?.closest('.notification-container');
  
  if (dropdown && bellButton && notificationContainer) {
    const isClickInside = notificationContainer.contains(event.target);
    if (!isClickInside) {
      dropdown.classList.add('hidden');
      document.removeEventListener('click', handleNotificationOutsideClick);
    }
  }
}

window.closeNotificationDropdown = function() {
  const dropdown = document.getElementById('notification-dropdown');
  if (dropdown) {
    dropdown.classList.add('hidden');
    document.removeEventListener('click', handleNotificationOutsideClick);
  }
};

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

  // Account deletion modal
  const accountModal = document.getElementById('account-delete-modal');
  const accountOpeners = document.querySelectorAll('[data-open-delete-modal]');
  const accountClosers = document.querySelectorAll('[data-close-delete-modal]');

  const toggleAccountModal = (open) => {
    if (!accountModal) return;
    accountModal.classList.toggle('hidden', !open);
    accountModal.setAttribute('aria-hidden', open ? 'false' : 'true');
    document.body.style.overflow = open ? 'hidden' : 'auto';
  };

  accountOpeners.forEach(btn => btn.addEventListener('click', () => toggleAccountModal(true)));
  accountClosers.forEach(btn => btn.addEventListener('click', () => toggleAccountModal(false)));

  if (accountModal) {
    accountModal.addEventListener('click', (event) => {
      if (event.target === accountModal) {
        toggleAccountModal(false);
      }
    });
  }

  document.addEventListener('keydown', (event) => {
    if (event.key === 'Escape' && accountModal && !accountModal.classList.contains('hidden')) {
      toggleAccountModal(false);
    }
  });

  // Notification badge update functionality
  window.updateNotificationBadge = function(count) {
    const badge = document.getElementById('notification-badge');
    if (!badge) return;

    if (count > 0) {
      badge.textContent = count > 99 ? '99+' : count;
      badge.style.display = 'flex';
    } else {
      badge.style.display = 'none';
    }
  };

  // Notification dropdown event handlers
  const markAllReadBtn = document.getElementById('mark-all-read-btn');
  if (markAllReadBtn) {
    markAllReadBtn.addEventListener('click', function() {
      // Make AJAX request to mark all as read
      fetch('/api/notifications/mark-all-read', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrfToken
        }
      })
      .then(response => response.json())
      .then(data => {
        if (data.status === 'ok') {
          // Update all notification items to appear read
          const notificationItems = document.querySelectorAll('.notification-item');
          notificationItems.forEach(item => {
            item.classList.remove('bg-blue-50', 'font-semibold');
            const markReadBtn = item.querySelector('.mark-read-btn');
            if (markReadBtn) {
              markReadBtn.remove();
            }
          });
          
          // Hide the badge and "Mark all as read" button
          updateNotificationBadge(0);
          markAllReadBtn.style.display = 'none';
        }
      })
      .catch(error => {
        console.error('Error marking all as read:', error);
      });
    });
  }

  // Individual mark as read buttons
  document.addEventListener('click', function(event) {
    if (event.target.classList.contains('mark-read-btn')) {
      const notificationId = event.target.getAttribute('data-notification-id');
      const notificationItem = event.target.closest('.notification-item');
      
      // Make AJAX request to mark as read
      fetch(`/api/notifications/${notificationId}/mark-read`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrfToken
        }
      })
      .then(response => response.json())
      .then(data => {
        if (data.status === 'ok') {
          // Update this notification item to appear read
          notificationItem.classList.remove('bg-blue-50', 'font-semibold');
          event.target.remove();
          
          // Update badge count
          const badge = document.getElementById('notification-badge');
          if (badge) {
            let currentCount = parseInt(badge.textContent.replace('+', '')) || 0;
            let newCount = Math.max(0, currentCount - 1);
            updateNotificationBadge(newCount);
            
            // Hide "Mark all as read" button if no unread notifications
            if (newCount === 0) {
              const markAllBtn = document.getElementById('mark-all-read-btn');
              if (markAllBtn) {
                markAllBtn.style.display = 'none';
              }
            }
          }
        }
      })
      .catch(error => {
        console.error('Error marking notification as read:', error);
      });
    }
  });

  // Close notification dropdown on Escape key
  document.addEventListener('keydown', function(event) {
    if (event.key === 'Escape') {
      const dropdown = document.getElementById('notification-dropdown');
      if (dropdown && !dropdown.classList.contains('hidden')) {
        closeNotificationDropdown();
      }
    }
  });

  // Price recommendation functionality
  const getRecommendationBtn = document.getElementById('get-recommendation-btn');
  const useRecommendedPriceBtn = document.getElementById('use-recommended-price-btn');

  // Function to check if required fields are filled
  function checkRequiredFields() {
    const transportSelect = document.querySelector('select[name="trip[transportation_mean]"]');
    const departureInput = document.querySelector('input[name="trip[departure_time]"]');
    const arrivalInput = document.querySelector('input[name="trip[arrival_time]"]');

    const transportFilled = transportSelect && transportSelect.value !== '';
    const departureFilled = departureInput && departureInput.value !== '';
    const arrivalFilled = arrivalInput && arrivalInput.value !== '';

    return transportFilled && departureFilled && arrivalFilled;
  }

  // Function to enable/disable recommendation button
  function updateRecommendationButton() {
    if (getRecommendationBtn) {
      getRecommendationBtn.disabled = !checkRequiredFields();
    }
  }

  // Add event listeners to required fields
  const transportSelect = document.querySelector('select[name="trip[transportation_mean]"]');
  const departureInput = document.querySelector('input[name="trip[departure_time]"]');
  const arrivalInput = document.querySelector('input[name="trip[arrival_time]"]');

  if (transportSelect) {
    transportSelect.addEventListener('change', updateRecommendationButton);
  }
  if (departureInput) {
    departureInput.addEventListener('input', updateRecommendationButton);
  }
  if (arrivalInput) {
    arrivalInput.addEventListener('input', updateRecommendationButton);
  }

  // Initial check
  updateRecommendationButton();

  if (getRecommendationBtn) {
  getRecommendationBtn.addEventListener('click', function() {
    // Show loading indicator and hide other messages
    const loadingIndicator = document.getElementById('loading-indicator');
    const successMessage = document.getElementById('success-message');
    const errorMessage = document.getElementById('error-message');
    const recommendationResult = document.getElementById('recommendation-result');

    loadingIndicator.style.display = 'inline';
    successMessage.style.display = 'none';
    errorMessage.style.display = 'none';
    getRecommendationBtn.disabled = true;

    // Simulate API call delay
    setTimeout(function() {
      loadingIndicator.style.display = 'none';
      getRecommendationBtn.disabled = false;

      // Get form data for the recommendation request
      const transportSelect = document.querySelector('select[name="trip[transportation_mean]"]');
      const sourceCityInput = document.querySelector('input[name="trip[source_city]"]');
      const destinationCityInput = document.querySelector('input[name="trip[destination_city]"]');
      const departureInput = document.querySelector('input[name="trip[departure_time]"]');
      const arrivalInput = document.querySelector('input[name="trip[arrival_time]"]');

      const formData = {
        transportation_mean: transportSelect ? transportSelect.value : '',
        source_city: sourceCityInput ? sourceCityInput.value : '',
        destination_city: destinationCityInput ? destinationCityInput.value : '',
        departure_time: departureInput ? departureInput.value : '',
        arrival_time: arrivalInput ? arrivalInput.value : ''
      };

      // Make AJAX call to get recommendation
      fetch('/admin/trips/recommendation', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrfToken
        },
        body: JSON.stringify(formData)
      })
      .then(response => response.json())
      .then(data => {
        const recommendationContent = document.getElementById('recommendation-content');
        const noRecommendationMessage = document.getElementById('no-recommendation-message');
        const recommendedPriceValue = document.getElementById('recommended-price-value');
        const similarTripsCount = document.getElementById('similar-trips-count');

        if (data.error) {
          // Show error message
          errorMessage.textContent = data.error;
          errorMessage.style.display = 'block';
          recommendationResult.style.display = 'none';
        } else if (data.recommended_price) {
          // Show recommendation
          recommendedPriceValue.textContent = '€' + data.recommended_price;
          similarTripsCount.textContent = data.count;
          recommendationContent.style.display = 'block';
          noRecommendationMessage.style.display = 'none';
          if (useRecommendedPriceBtn) useRecommendedPriceBtn.disabled = false;
          successMessage.style.display = 'block';
          recommendationResult.style.display = 'block';
        } else {
          // Show no recommendation message
          recommendationContent.style.display = 'none';
          noRecommendationMessage.style.display = 'block';
          if (useRecommendedPriceBtn) useRecommendedPriceBtn.disabled = true;
          successMessage.style.display = 'block';
          recommendationResult.style.display = 'block';
        }
      })
      .catch(error => {
        console.error('Error fetching recommendation:', error);
        errorMessage.textContent = 'Failed to calculate recommendation. Please try again.';
        errorMessage.style.display = 'block';
        recommendationResult.style.display = 'none';
      });
    }, 1500); // Simulate 1.5 second delay
  });
  }

  if (useRecommendedPriceBtn) {
    useRecommendedPriceBtn.addEventListener('click', function() {
      const recommendedPriceValue = document.getElementById('recommended-price-value');
      const priceInput = document.querySelector('input[name="trip[price]"]');

      if (recommendedPriceValue && priceInput) {
        // Extract numeric value from the displayed price (remove € symbol)
        const recommendedPrice = recommendedPriceValue.textContent.replace('€', '').trim();
        priceInput.value = recommendedPrice;
      }
    });
  }
});
