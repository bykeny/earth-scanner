# BDD Testing Guide

This project uses **WhiteBread** (Gherkin/Cucumber) for BDD testing and **Hound** for browser automation.

## Overview

The BDD tests are written in Gherkin syntax and located in the `features/` directory. They cover:

- **User Registration (FR-01)** - `features/registration.feature`
- **User Login (FR-02)** - `features/login.feature`

## Test Structure

```
features/
├── registration.feature      # Registration scenarios
├── login.feature            # Login scenarios
└── steps/
    ├── registration_steps.exs  # Step definitions for registration
    └── login_steps.exs         # Step definitions for login

test/bdd/
├── registration_test.exs    # Test runner for registration feature
└── login_test.exs          # Test runner for login feature
```

## Prerequisites

### 1. Install ChromeDriver (for Hound browser automation)

**Windows:**
```powershell
# Using Chocolatey
choco install chromedriver

# Or download manually from:
# https://chromedriver.chromium.org/downloads
```

**macOS:**
```bash
brew install chromedriver
```

**Linux:**
```bash
sudo apt-get install chromium-chromedriver
```

### 2. Verify ChromeDriver is installed
```bash
chromedriver --version
```

## Running BDD Tests

### Run all BDD tests
```bash
mix test test/bdd/
```

### Run specific feature tests
```bash
# Registration tests only
mix test test/bdd/registration_test.exs

# Login tests only
mix test test/bdd/login_test.exs
```

### Run with detailed output
```bash
mix test test/bdd/ --trace
```

## Test Coverage

### Registration Feature (FR-01)
- ✅ Successful registration with all fields
- ✅ Successful registration with only required fields
- ✅ Missing required fields (username, password, email, phone)
- ✅ Invalid email format
- ✅ Short username (< 3 characters)
- ✅ Short password (< 8 characters)
- ✅ Duplicate username
- ✅ Future birthdate validation
- ✅ Navigation to login page
- ✅ Default role assignment

### Login Feature (FR-02)
- ✅ Successful login with valid credentials
- ✅ Invalid username
- ✅ Invalid password
- ✅ Missing username
- ✅ Missing password
- ✅ Navigation to registration page
- ✅ Login form display

## Writing New BDD Tests

### 1. Create a feature file
```gherkin
# features/my_feature.feature
Feature: My Feature
  As a user
  I want to do something
  So that I can achieve a goal

  Scenario: Do something successfully
    Given I am on the page
    When I perform an action
    Then I should see the result
```

### 2. Create step definitions
```elixir
# features/steps/my_feature_steps.exs
defmodule Steps.MyFeatureSteps do
  use WhiteBread.Context
  use Hound.Helpers

  given_ ~r/^I am on the page$/, fn state ->
    navigate_to("http://localhost:4000/my-page")
    {:ok, state}
  end

  when_ ~r/^I perform an action$/, fn state ->
    # Your action code
    {:ok, state}
  end

  then_ ~r/^I should see the result$/, fn state ->
    assert visible_page_text() =~ "Expected text"
    {:ok, state}
  end
end
```

### 3. Create test runner
```elixir
# test/bdd/my_feature_test.exs
defmodule Earthscanner.BDD.MyFeatureTest do
  use ExUnit.Case
  use WhiteBread.Feature

  feature_file "features/my_feature.feature"
  steps_module Steps.MyFeatureSteps
end
```

## Troubleshooting

### ChromeDriver not found
Ensure ChromeDriver is in your PATH:
```bash
which chromedriver  # macOS/Linux
where chromedriver  # Windows
```

### Port already in use
The test server runs on port 4000. If it's already in use:
```bash
# Find and kill the process using port 4000
# Windows
netstat -ano | findstr :4000
taskkill /PID <PID> /F

# macOS/Linux
lsof -ti:4000 | xargs kill -9
```

### Database connection issues
Ensure PostgreSQL is running and the test database exists:
```bash
mix ecto.create
mix ecto.migrate
```

### Tests timing out
Increase the timeout in the step definitions:
```elixir
:timer.sleep(1000)  # Wait 1 second
```

## Best Practices

1. **Keep scenarios focused** - Each scenario should test one specific behavior
2. **Use descriptive names** - Make it clear what each scenario tests
3. **Follow Given-When-Then** - Structure scenarios properly
4. **Avoid implementation details** - Write scenarios from user perspective
5. **Clean up test data** - Use `Background` to ensure clean state
6. **Wait for async operations** - Add appropriate sleep/wait calls

## CI/CD Integration

To run BDD tests in CI/CD, ensure:
1. ChromeDriver is installed in the CI environment
2. PostgreSQL is running
3. The test server can start on port 4000
4. Run with headless Chrome (already configured)

```yaml
# Example GitHub Actions
- name: Run BDD Tests
  run: |
    mix ecto.create
    mix ecto.migrate
    mix test test/bdd/
```

## References

- [WhiteBread Documentation](https://hexdocs.pm/white_bread/)
- [Hound Documentation](https://hexdocs.pm/hound/)
- [Gherkin Syntax Reference](https://cucumber.io/docs/gherkin/)
