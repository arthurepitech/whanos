#!/bin/bash

set -e

# Variables
default_lang="default"
project_dir=$(pwd)
lang="$default_lang"
config_file="whanos.yml"

# Functions
function detect_language() {
    if [ -f "Dockerfile" ]; then
        echo "Detected Dockerfile in the project directory."
        lang="docker"
    elif [ -f "requirements.txt" ]; then
        echo "Detected Python requirements.txt."
        lang="python"
    elif [ -f "package.json" ]; then
        echo "Detected Node.js package.json."
        lang="nodejs"
    else
        echo "WARNING: No recognized project files detected. Defaulting to $default_lang."
    fi
}

function parse_config() {
    if [ ! -f "$config_file" ]; then
        echo "ERROR: Configuration file $config_file not found."
        exit 1
    fi

    echo "Parsing configuration file: $config_file"
    base_image=$(grep -i '^base_image:' "$config_file" | awk '{print $2}')
    standalone_image=$(grep -i '^standalone_image:' "$config_file" | awk '{print $2}')
    deploy_command=$(grep -i '^deploy_command:' "$config_file" | cut -d':' -f2- | xargs)

    if [ -z "$base_image" ] || [ -z "$standalone_image" ]; then
        echo "ERROR: base_image or standalone_image not defined in $config_file."
        exit 1
    fi

    echo "Base image: $base_image"
    echo "Standalone image: $standalone_image"
    echo "Deploy command: $deploy_command"
}

function build_images() {
    echo "Building base image: $base_image"
    docker build -t "$base_image" -f "images/$lang/Dockerfile.base" .

    echo "Building standalone image: $standalone_image"
    docker build -t "$standalone_image" -f "images/$lang/Dockerfile.standalone" .
}

function deploy_application() {
    if [ -z "$deploy_command" ]; then
        echo "No deploy command specified in $config_file. Skipping deployment."
        return
    fi

    echo "Executing deploy command: $deploy_command"
    eval "$deploy_command"
}

# Main script execution
echo "Starting Whanos build process..."
detect_language
parse_config
build_images
deploy_application

echo "Whanos build process completed successfully."
