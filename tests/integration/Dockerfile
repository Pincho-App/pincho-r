FROM r-base:latest

# Install system dependencies for openssl and httr2
RUN apt-get update && apt-get install -y \
    libcurl4-openssl-dev \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

# Install R dependencies
RUN R -e 'install.packages(c("remotes"), repos="https://cloud.r-project.org")'

# Copy the package source
COPY . /pincho-r

# Install the local package with dependencies
RUN R -e 'remotes::install_local("/pincho-r", dependencies = TRUE)'

# Run the validation script
CMD ["Rscript", "/pincho-r/tests/integration/validate.R"]
