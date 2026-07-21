# stop-services-batch

`stop-services.bat` stops the Windows services listed in `services.txt`.

The script checks whether each service exists before attempting to stop it. It
requests Administrator permission through Windows User Account Control (UAC)
when it is not already running with elevated privileges.

## Usage

Preview the services without stopping them:

```bat
stop-services.bat /dry-run
```

Stop the services in the default list:

```bat
stop-services.bat
```

Use a custom services file:

```bat
stop-services.bat "C:\path\to\services.txt" /dry-run
```

Each line in the services file must contain a Windows service name. Lines that
start with `;` are treated as comments.

## Important

Stopping services can interrupt databases, remote-access tools, and dependent
applications. Run `/dry-run` first to review the list before stopping services.
