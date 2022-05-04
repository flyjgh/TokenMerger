if [ $# -lt 1 ]
then
    forge test --fork-url https://127.0.0.1:8545
else
    while getopts ":v" option; do
        case $option in
            v) # Run in verbose mode
                forge test --fork-url https://127.0.0.1:8545 -vvvv
                exit;;
            \?)
                echo "Error: Invalid option"
                exit;;
        esac
    done
fi
