# Contributing to Pincho R Library

Thank you for your interest in contributing!

## Development Setup

```r
# Clone the repo
# git clone https://github.com/Pincho-App/pincho-r.git

# Install dependencies
install.packages(c("httr2", "R6", "rlang", "openssl", "testthat", "devtools"))

# Load the package for development
devtools::load_all()
```

## Running Tests

```r
devtools::test()

# With coverage
covr::package_coverage()
```

## Code Quality

```r
# Check package
devtools::check()

# Rebuild documentation
devtools::document()
```

## Pull Request Process

1. Fork the repository
2. Create a feature branch
3. Write tests for your changes
4. Run `devtools::check()` — must pass with zero errors/warnings
5. Submit a pull request

## Code Style

- Follow the [tidyverse style guide](https://style.tidyverse.org/)
- Use roxygen2 for documentation
- All exported functions must have `@examples`

## Reporting Issues

Open an issue at https://github.com/Pincho-App/pincho-r/issues
