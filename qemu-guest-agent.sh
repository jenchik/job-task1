#!/bin/sh
# qemu-guest-agent init script for Alpine Linux without systemd/openrc
# This script manages the QEMU Guest Agent daemon

# Configuration
DAEMON="/usr/bin/qemu-ga"
PIDFILE="/var/run/qemu-ga.pid"
LOGFILE="/var/log/qemu-ga.log"
DAEMON_ARGS="-m virtio-serial -p /dev/vport0p1 -l ${LOGFILE} -d"

# Check if daemon exists
if [ ! -x "${DAEMON}" ]; then
    echo "Error: ${DAEMON} not found or not executable"
    echo "Please install qemu-guest-agent package first: apk add qemu-guest-agent"
    exit 1
fi

# Function to get PID
get_pid() {
    if [ -f "${PIDFILE}" ]; then
        cat "${PIDFILE}"
    fi
}

# Function to check if process is running
is_running() {
    local pid=$(get_pid)
    if [ -n "${pid}" ]; then
        if kill -0 "${pid}" 2>/dev/null; then
            return 0
        else
            # PID file exists but process is not running
            rm -f "${PIDFILE}"
            return 1
        fi
    fi
    return 1
}

# Function to start the daemon
start() {
    if is_running; then
        echo "qemu-guest-agent is already running (PID: $(get_pid))"
        return 0
    fi

    echo "Starting qemu-guest-agent..."
    
    # Ensure log file exists
    touch "${LOGFILE}" 2>/dev/null
    
    # Start the daemon
    ${DAEMON} ${DAEMON_ARGS} &
    local pid=$!
    
    # Wait a moment to see if it starts successfully
    sleep 1
    
    if kill -0 "${pid}" 2>/dev/null; then
        echo "${pid}" > "${PIDFILE}"
        echo "qemu-guest-agent started successfully (PID: ${pid})"
        return 0
    else
        echo "Failed to start qemu-guest-agent"
        return 1
    fi
}

# Function to stop the daemon
stop() {
    if ! is_running; then
        echo "qemu-guest-agent is not running"
        return 0
    fi

    local pid=$(get_pid)
    echo "Stopping qemu-guest-agent (PID: ${pid})..."
    
    # Try graceful shutdown first
    kill "${pid}" 2>/dev/null
    
    # Wait for process to stop (max 10 seconds)
    local count=0
    while kill -0 "${pid}" 2>/dev/null && [ ${count} -lt 10 ]; do
        sleep 1
        count=$((count + 1))
    done
    
    # Force kill if still running
    if kill -0 "${pid}" 2>/dev/null; then
        echo "Process did not stop gracefully, forcing..."
        kill -9 "${pid}" 2>/dev/null
        sleep 1
    fi
    
    rm -f "${PIDFILE}"
    echo "qemu-guest-agent stopped"
    return 0
}

# Function to restart the daemon
restart() {
    echo "Restarting qemu-guest-agent..."
    stop
    sleep 2
    start
}

# Function to show status
status() {
    if is_running; then
        local pid=$(get_pid)
        echo "qemu-guest-agent is running (PID: ${pid})"
        return 0
    else
        echo "qemu-guest-agent is not running"
        return 1
    fi
}

# Function to install autostart
install_autostart() {
    local script_path=$(readlink -f "$0")
    local autostart_methods=0
    
    echo "Installing autostart for qemu-guest-agent..."
    
    # Method 1: /etc/local.d (preferred for Alpine)
    if [ -d "/etc/local.d" ]; then
        echo "Installing to /etc/local.d/qemu-ga.start..."
        cat > /etc/local.d/qemu-ga.start << EOF
#!/bin/sh
# Autostart qemu-guest-agent
${script_path} start
EOF
        chmod +x /etc/local.d/qemu-ga.start
        echo "✓ Installed to /etc/local.d/"
        autostart_methods=$((autostart_methods + 1))
    fi
    
    # Method 2: /etc/init.d link (if directory exists)
    if [ -d "/etc/init.d" ]; then
        if [ ! -L "/etc/init.d/qemu-ga" ]; then
            echo "Creating symlink in /etc/init.d/..."
            ln -s "${script_path}" /etc/init.d/qemu-ga
            echo "✓ Symlink created at /etc/init.d/qemu-ga"
            autostart_methods=$((autostart_methods + 1))
        else
            echo "✓ Symlink already exists at /etc/init.d/qemu-ga"
        fi
    fi
    
    # Method 3: crontab entry as fallback
    if ! crontab -l 2>/dev/null | grep -q "${script_path}"; then
        echo "Adding crontab @reboot entry..."
        (crontab -l 2>/dev/null; echo "@reboot ${script_path} start") | crontab -
        echo "✓ Added to crontab"
        autostart_methods=$((autostart_methods + 1))
    else
        echo "✓ Crontab entry already exists"
    fi
    
    if [ ${autostart_methods} -gt 0 ]; then
        echo ""
        echo "Autostart installed successfully!"
        echo "qemu-guest-agent will start automatically on system boot"
    else
        echo ""
        echo "Warning: Could not install autostart"
        echo "Please manually configure autostart for your system"
        return 1
    fi
}

# Function to uninstall autostart
uninstall_autostart() {
    local script_path=$(readlink -f "$0")
    
    echo "Uninstalling autostart for qemu-guest-agent..."
    
    # Remove from /etc/local.d
    if [ -f "/etc/local.d/qemu-ga.start" ]; then
        rm -f /etc/local.d/qemu-ga.start
        echo "✓ Removed from /etc/local.d/"
    fi
    
    # Remove from /etc/init.d
    if [ -L "/etc/init.d/qemu-ga" ]; then
        rm -f /etc/init.d/qemu-ga
        echo "✓ Removed from /etc/init.d/"
    fi
    
    # Remove from crontab
    if crontab -l 2>/dev/null | grep -q "${script_path}"; then
        crontab -l 2>/dev/null | grep -v "${script_path}" | crontab -
        echo "✓ Removed from crontab"
    fi
    
    echo "Autostart uninstalled successfully"
}

# Function to show usage
usage() {
    cat << EOF
Usage: $0 {start|stop|restart|status|install-autostart|uninstall-autostart}

Commands:
    start               Start qemu-guest-agent
    stop                Stop qemu-guest-agent
    restart             Restart qemu-guest-agent
    status              Show qemu-guest-agent status
    install-autostart   Install autostart on system boot
    uninstall-autostart Remove autostart from system boot

EOF
}

# Main script logic
case "$1" in
    start)
        start
        ;;
    stop)
        stop
        ;;
    restart)
        restart
        ;;
    status)
        status
        ;;
    install-autostart)
        install_autostart
        ;;
    uninstall-autostart)
        uninstall_autostart
        ;;
    *)
        usage
        exit 1
        ;;
esac

exit $?
