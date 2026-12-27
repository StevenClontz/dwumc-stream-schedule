// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Page refreshes morph in HTML where every <details> is closed. Leave them as the reader had them.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target instanceof HTMLDetailsElement && event.detail.attributeName === "open") event.preventDefault()
})
