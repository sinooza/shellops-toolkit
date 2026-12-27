# ShellOps v0.2.0-preview — Helpdesk & IT Operations
# Rebased on the latest supplied working Windows helpdesk toolkit baseline.
# Includes local diagnostics, embedded MMC, read-only ServiceDesk and a Horizon placeholder.
# Review docs/TESTING.md; Windows workstation validation is required before production use.
#        IT Utilities Clear button, duplicate-resize-handler cleanup.
# Preserves existing local tools, MMC behavior, Horizon placeholder, and
# read-only ServiceDesk contract. Validate on target Windows workstation.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Native Windows placeholder for the target field.
if (-not ("ShellOpsCueBannerV2" -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class ShellOpsCueBannerV2
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern IntPtr SendMessage(
        IntPtr hWnd, int msg, IntPtr wParam, string lParam);

    public static void SetCueBanner(IntPtr hWnd, string text)
    {
        SendMessage(hWnd, 0x1501, new IntPtr(1), text);
    }
}
'@
}

# Native window helpers used to host MMC inside the ShellOps workspace.
if (-not ("ShellOpsNativeWindowV2" -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class ShellOpsNativeWindowV2
{
    public const int GWL_STYLE = -16;
    public const long WS_CHILD = 0x40000000L;
    public const long WS_POPUP = unchecked((long)0x80000000L);
    public const long WS_CAPTION = 0x00C00000L;
    public const long WS_THICKFRAME = 0x00040000L;
    public const long WS_SYSMENU = 0x00080000L;
    public const long WS_MINIMIZEBOX = 0x00020000L;
    public const long WS_MAXIMIZEBOX = 0x00010000L;
    public const uint SWP_NOZORDER = 0x0004;
    public const uint SWP_NOACTIVATE = 0x0010;
    public const uint SWP_FRAMECHANGED = 0x0020;
    public const int SW_SHOW = 5;

    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll", SetLastError=true)]
    private static extern bool EnumWindows(EnumWindowsProc callback, IntPtr lParam);
    [DllImport("user32.dll", SetLastError=true)]
    private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")]
    public static extern IntPtr GetParent(IntPtr hWnd);
    [DllImport("user32.dll", SetLastError=true)]
    private static extern IntPtr SetParent(IntPtr hWndChild, IntPtr hWndNewParent);

    public static IntPtr SetParentChecked(IntPtr child, IntPtr parent, out int error)
    {
        // Clear the cached last P/Invoke error so a successful SetParent call
        // is not misreported because of an unrelated earlier Windows API call.
        Marshal.SetLastPInvokeError(0);
        IntPtr previousParent = SetParent(child, parent);
        error = Marshal.GetLastWin32Error();
        return previousParent;
    }

    public static IntPtr FindTopLevelWindowForProcess(int targetProcessId)
    {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr hWnd, IntPtr lParam) {
            uint processId;
            GetWindowThreadProcessId(hWnd, out processId);
            if (processId == (uint)targetProcessId && IsWindowVisible(hWnd) && GetParent(hWnd) == IntPtr.Zero) {
                found = hWnd;
                return false;
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    [DllImport("user32.dll", SetLastError=true)]
    public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter,
        int X, int Y, int cx, int cy, uint uFlags);
    [DllImport("user32.dll")]
    public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW", SetLastError=true)]
    private static extern IntPtr GetWindowLongPtr64(IntPtr hWnd, int nIndex);
    [DllImport("user32.dll", EntryPoint="GetWindowLongW", SetLastError=true)]
    private static extern IntPtr GetWindowLong32(IntPtr hWnd, int nIndex);
    [DllImport("user32.dll", EntryPoint="SetWindowLongPtrW", SetLastError=true)]
    private static extern IntPtr SetWindowLongPtr64(IntPtr hWnd, int nIndex, IntPtr dwNewLong);
    [DllImport("user32.dll", EntryPoint="SetWindowLongW", SetLastError=true)]
    private static extern IntPtr SetWindowLong32(IntPtr hWnd, int nIndex, IntPtr dwNewLong);

    public static long GetStyle(IntPtr hWnd) {
        return IntPtr.Size == 8 ? GetWindowLongPtr64(hWnd, GWL_STYLE).ToInt64()
                                : GetWindowLong32(hWnd, GWL_STYLE).ToInt64();
    }
    public static void SetStyle(IntPtr hWnd, long style) {
        IntPtr value = new IntPtr(style);
        if (IntPtr.Size == 8) SetWindowLongPtr64(hWnd, GWL_STYLE, value);
        else SetWindowLong32(hWnd, GWL_STYLE, value);
    }
}
'@
}

[System.Windows.Forms.Application]::EnableVisualStyles()

# Main window
$form = New-Object System.Windows.Forms.Form
$form.Text = "ShellOps Toolkit"
$form.Size = New-Object System.Drawing.Size(1120, 740)
$form.MinimumSize = New-Object System.Drawing.Size(920, 620)
$form.StartPosition = "CenterScreen"
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$form.BackColor = [System.Drawing.Color]::FromArgb(243, 246, 250)
$form.Font = New-Object System.Drawing.Font("Segoe UI", 10)

# Header
$header = New-Object System.Windows.Forms.Panel
$header.Dock = "Top"
$header.Height = 78
$header.BackColor = [System.Drawing.Color]::FromArgb(23, 34, 53)
$form.Controls.Add($header)

$title = New-Object System.Windows.Forms.Label
$title.Text = "ShellOps Toolkit"
$title.ForeColor = [System.Drawing.Color]::White
$title.Font = New-Object System.Drawing.Font(
    "Segoe UI Semibold", 18, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(26, 12)
$title.AutoSize = $true
$header.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "IT OPERATIONS WORKSPACE  |  Version 0.2.0-preview  |  LOCAL + SERVICEDESK"
$subtitle.ForeColor = [System.Drawing.Color]::FromArgb(190, 205, 220)
$subtitle.Location = New-Object System.Drawing.Point(29, 48)
$subtitle.AutoSize = $true
$header.Controls.Add($subtitle)

# Navigation panel
$nav = New-Object System.Windows.Forms.Panel
$nav.Dock = "Left"
$nav.Width = 205
$nav.BackColor = [System.Drawing.Color]::FromArgb(23, 34, 53)
$form.Controls.Add($nav)

# Main content panel
$content = New-Object System.Windows.Forms.Panel
$content.Dock = "Fill"
$content.Padding = New-Object System.Windows.Forms.Padding(28, 24, 28, 20)
$form.Controls.Add($content)
$form.Controls.SetChildIndex($content, 0)

$heading = New-Object System.Windows.Forms.Label
$heading.Text = "Dashboard"
$heading.Font = New-Object System.Drawing.Font(
    "Segoe UI Semibold", 21, [System.Drawing.FontStyle]::Bold)
$heading.Location = New-Object System.Drawing.Point(28, 22)
$heading.AutoSize = $true
$content.Controls.Add($heading)

$description = New-Object System.Windows.Forms.Label
$description.Text = "Your local helpdesk toolbox. One useful feature at a time."
$description.Location = New-Object System.Drawing.Point(31, 66)
$description.AutoSize = $true
$content.Controls.Add($description)

# IT Utilities workspace
$utilityPanel = New-Object System.Windows.Forms.Panel
$utilityPanel.Location = New-Object System.Drawing.Point(24, 110)
$utilityPanel.Size = New-Object System.Drawing.Size(620, 370)
$utilityPanel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$utilityPanel.Visible = $false
$content.Controls.Add($utilityPanel)

# Shared hostname/IP field
$pingInput = New-Object System.Windows.Forms.TextBox
$pingInput.Location = New-Object System.Drawing.Point(0, 0)
$pingInput.Size = New-Object System.Drawing.Size(220, 30)
$pingInput.Text = ""
$utilityPanel.Controls.Add($pingInput)

$form.Add_Shown({
    [ShellOpsCueBannerV2]::SetCueBanner(
        $pingInput.Handle, "Enter hostname or IP")
    try {
        [ShellOpsCueBannerV2]::SetCueBanner(
            $sdFilter.Handle, "Filter loaded tickets")
    } catch {}
})

# Ping button
$pingButton = New-Object System.Windows.Forms.Button
$pingButton.Text = "Ping"
$pingButton.Location = New-Object System.Drawing.Point(230, 0)
$pingButton.Size = New-Object System.Drawing.Size(70, 32)
$utilityPanel.Controls.Add($pingButton)

# DNS Lookup button
$dnsButton = New-Object System.Windows.Forms.Button
$dnsButton.Text = "DNS Lookup"
$dnsButton.Location = New-Object System.Drawing.Point(310, 0)
$dnsButton.Size = New-Object System.Drawing.Size(90, 32)
$utilityPanel.Controls.Add($dnsButton)

# Dameware MRC launcher
$mrcButton = New-Object System.Windows.Forms.Button
$mrcButton.Text = "Open MRC"
$mrcButton.Location = New-Object System.Drawing.Point(410, 0)
$mrcButton.Size = New-Object System.Drawing.Size(75, 32)
$utilityPanel.Controls.Add($mrcButton)

# Copy Results button
$copyButton = New-Object System.Windows.Forms.Button
$copyButton.Text = "Copy Results"
$copyButton.Location = New-Object System.Drawing.Point(495, 0)
$copyButton.Size = New-Object System.Drawing.Size(115, 32)
$utilityPanel.Controls.Add($copyButton)

# Secondary local-machine information actions
$clearButton = New-Object System.Windows.Forms.Button
$clearButton.Text = "Clear"
$clearButton.Location = New-Object System.Drawing.Point(196, 328)
$clearButton.Size = New-Object System.Drawing.Size(120, 32)
$clearButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Right
$utilityPanel.Controls.Add($clearButton)

$systemButton = New-Object System.Windows.Forms.Button
$systemButton.Text = "System Info"
$systemButton.Location = New-Object System.Drawing.Point(330, 328)
$systemButton.Size = New-Object System.Drawing.Size(130, 32)
$systemButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Right
$utilityPanel.Controls.Add($systemButton)

$networkButton = New-Object System.Windows.Forms.Button
$networkButton.Text = "Network Info"
$networkButton.Location = New-Object System.Drawing.Point(470, 328)
$networkButton.Size = New-Object System.Drawing.Size(140, 32)
$networkButton.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Right
$utilityPanel.Controls.Add($networkButton)

# Results area
$outputBox = New-Object System.Windows.Forms.TextBox
$outputBox.Location = New-Object System.Drawing.Point(0, 124)
$outputBox.Size = New-Object System.Drawing.Size(600, 190)
$outputBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$outputBox.Multiline = $true
$outputBox.ReadOnly = $true
$outputBox.ScrollBars = "Vertical"
$outputBox.WordWrap = $false
$outputBox.Font = New-Object System.Drawing.Font("Consolas", 10)
$utilityPanel.Controls.Add($outputBox)

# Status display
$status = New-Object System.Windows.Forms.Label
$status.Text = "Ready | Local mode"
$status.Dock = "Bottom"
$status.Height = 28
$status.TextAlign = "MiddleLeft"
$status.Padding = New-Object System.Windows.Forms.Padding(10, 0, 0, 0)
$status.BackColor = [System.Drawing.Color]::FromArgb(220, 226, 234)
$form.Controls.Add($status)

# Dashboard workspace. All displayed values are read locally; no remote monitoring is implied.
$dashboardPanel = New-Object System.Windows.Forms.Panel
$dashboardPanel.Location = New-Object System.Drawing.Point(24, 108)
$dashboardPanel.Size = New-Object System.Drawing.Size(700, 470)
$dashboardPanel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$dashboardPanel.BackColor = [System.Drawing.Color]::Transparent
$content.Controls.Add($dashboardPanel)

function New-DashboardCard {
    param([string]$Title, [string]$Value, [int]$X, [int]$Y, [int]$Width, [int]$Height = 112)
    $card = New-Object System.Windows.Forms.Panel
    $card.Location = New-Object System.Drawing.Point($X, $Y)
    $card.Size = New-Object System.Drawing.Size($Width, $Height)
    $card.BackColor = [System.Drawing.Color]::White
    $card.Tag = [int]($X / 286)
    $card.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle

    $cap = New-Object System.Windows.Forms.Label
    $cap.Text = $Title.ToUpperInvariant()
    $cap.Location = New-Object System.Drawing.Point(16, 13)
    $cap.AutoSize = $true
    $cap.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
    $cap.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
    $card.Controls.Add($cap)

    $val = New-Object System.Windows.Forms.Label
    $val.Text = $Value
    $val.Location = New-Object System.Drawing.Point(16, 43)
    $val.Size = New-Object System.Drawing.Size(($Width - 32), 48)
    $val.AutoEllipsis = $true
    $val.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
    $val.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 15, [System.Drawing.FontStyle]::Bold)
    $card.Controls.Add($val)
    $dashboardPanel.Controls.Add($card)
    return $val
}

[void](New-DashboardCard -Title "Workstation" -Value $env:COMPUTERNAME -X 0 -Y 0 -Width 270)
[void](New-DashboardCard -Title "Signed-in user" -Value $env:USERNAME -X 286 -Y 0 -Width 270)
[void](New-DashboardCard -Title "Domain / Workgroup" -Value ($env:USERDOMAIN) -X 572 -Y 0 -Width 270)
$dashOsValue = New-DashboardCard -Title "Operating system" -Value "Loading local system details..." -X 0 -Y 128 -Width 420
$dashPowerShellValue = New-DashboardCard -Title "PowerShell" -Value ($PSVersionTable.PSVersion.ToString()) -X 436 -Y 128 -Width 220

$quickLabel = New-Object System.Windows.Forms.Label
$quickLabel.Text = "QUICK ACCESS"
$quickLabel.Location = New-Object System.Drawing.Point(2, 270)
$quickLabel.AutoSize = $true
$quickLabel.ForeColor = [System.Drawing.Color]::FromArgb(90, 106, 128)
$quickLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$dashboardPanel.Controls.Add($quickLabel)

$dashUtilityButton = New-Object System.Windows.Forms.Button
$dashUtilityButton.Text = "Open IT Utilities"
$dashUtilityButton.Location = New-Object System.Drawing.Point(0, 300)
$dashUtilityButton.Size = New-Object System.Drawing.Size(190, 42)
$dashboardPanel.Controls.Add($dashUtilityButton)

$dashAdminButton = New-Object System.Windows.Forms.Button
$dashAdminButton.Text = "Open Admin Consoles"
$dashAdminButton.Location = New-Object System.Drawing.Point(202, 300)
$dashAdminButton.Size = New-Object System.Drawing.Size(205, 42)
$dashboardPanel.Controls.Add($dashAdminButton)

$dashboardNote = New-Object System.Windows.Forms.Label
$dashboardNote.Text = "Local workspace ready. Remote actions are only performed when you launch a specific tool."
$dashboardNote.Location = New-Object System.Drawing.Point(2, 365)
$dashboardNote.Size = New-Object System.Drawing.Size(760, 36)
$dashboardNote.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
$dashboardPanel.Controls.Add($dashboardNote)

try {
    $localOS = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    $dashOsValue.Text = $localOS.Caption
} catch {
    $dashOsValue.Text = "Unavailable"
}

# Shared Active Target Profile. This is local UI state only; it does not connect to targets.
$script:targetProfile = @{
    OriginalTarget = ""
    Addresses = @()
    DnsStatus = "Not resolved"
    PingStatus = "Not tested"
}

$targetProfileLabel = New-Object System.Windows.Forms.Label
$targetProfileLabel.Location = New-Object System.Drawing.Point(0, 78)
$targetProfileLabel.Size = New-Object System.Drawing.Size(600, 20)
$targetProfileLabel.AutoEllipsis = $true
$targetProfileLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$targetProfileLabel.Text = "TARGET: No target selected"
$utilityPanel.Controls.Add($targetProfileLabel)

$targetDetailsLabel = New-Object System.Windows.Forms.Label
$targetDetailsLabel.Location = New-Object System.Drawing.Point(0, 99)
$targetDetailsLabel.Size = New-Object System.Drawing.Size(600, 20)
$targetDetailsLabel.AutoEllipsis = $true
$targetDetailsLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$targetDetailsLabel.Text = "DNS: Not resolved | Addresses: none | Ping: Not tested"
$utilityPanel.Controls.Add($targetDetailsLabel)

function Update-TargetProfile {
    $profileTarget = $script:targetProfile.OriginalTarget
    if ([string]::IsNullOrWhiteSpace($profileTarget)) {
        $profileTarget = "No target selected"
    }

    $addressText = if ($script:targetProfile.Addresses -and $script:targetProfile.Addresses.Count -gt 0) {
        $script:targetProfile.Addresses -join ", "
    } else {
        "none"
    }

    $targetProfileLabel.Text = "TARGET: $profileTarget"
    $targetDetailsLabel.Text = "DNS: $($script:targetProfile.DnsStatus) | Addresses: $addressText | Ping: $($script:targetProfile.PingStatus)"
}

# Changing the target resets results belonging to the previous target.
$pingInput.Add_TextChanged({
    $script:targetProfile.OriginalTarget = $pingInput.Text.Trim()
    $script:targetProfile.Addresses = @()
    $script:targetProfile.DnsStatus = "Not resolved"
    $script:targetProfile.PingStatus = "Not tested"
    Update-TargetProfile
})

# Open MRC normally.
# Copy the target first if one is present.
# An empty target does not prevent MRC from opening.
$mrcButton.Add_Click({
    $mrcCandidates = @(
        "C:\Program Files (x86)\SolarWinds\Dameware Remote Support\DWRCC.exe",
        "C:\Program Files\SolarWinds\Dameware Remote Support\DWRCC.exe"
    )
    $mrcPath = $mrcCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    $target = $pingInput.Text.Trim()
    $targetCopied = $false

    if (-not $mrcPath) {
        $status.Text = "Dameware MRC executable not found."

        [System.Windows.Forms.MessageBox]::Show(
            ("Could not find Dameware MRC in either of:`r`n" + ($mrcCandidates -join "`r`n")),
            "ShellOps Toolkit",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null

        return
    }

    if (-not [string]::IsNullOrWhiteSpace($target)) {
        try {
            [System.Windows.Forms.Clipboard]::SetText($target)
            $targetCopied = $true
        }
        catch {
            $status.Text = "Clipboard unavailable. Opening MRC anyway."
        }
    }

    try {
        # No host arguments, passwords, or automatic connection switches.
        Start-Process -FilePath $mrcPath -ErrorAction Stop

        if ([string]::IsNullOrWhiteSpace($target)) {
            $status.Text = "MRC opened. No target entered."
        }
        elseif ($targetCopied) {
            $status.Text = "Target copied. Paste into MRC."
        }
        else {
            $status.Text = "MRC opened, but copying the target failed."
        }
    }
    catch {
        $status.Text = "Failed to open MRC: $($_.Exception.Message)"
    }
})

# Copy output to clipboard
$copyButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($outputBox.Text)) {
        $status.Text = "Nothing to copy."
        return
    }

    try {
        [System.Windows.Forms.Clipboard]::SetText($outputBox.Text)
        $status.Text = "Results copied to clipboard."
    }
    catch {
        $status.Text = "Copy failed: $($_.Exception.Message)"
    }
})

# Clear output area
$clearButton.Add_Click({
    $outputBox.Clear()
    $status.Text = "Output cleared."
})

# System information
$systemButton.Add_Click({
    try {
        $osName = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop |
            Select-Object -ExpandProperty Caption

        $outputBox.Text = @(
            "SYSTEM INFORMATION"
            "=================="
            "Computer: $env:COMPUTERNAME"
            "User: $env:USERNAME"
            "PowerShell: $($PSVersionTable.PSVersion)"
            ""
            $osName
        ) -join "`r`n"

        $status.Text = "System information loaded."
    }
    catch {
        $outputBox.Text = "System query failed:`r`n$($_.Exception.Message)"
        $status.Text = "System query failed."
    }
})

# Network information
$networkButton.Add_Click({
    try {
        $configs = Get-NetIPConfiguration -ErrorAction Stop |
            Where-Object { $_.IPv4Address }

        $lines = @("NETWORK INFORMATION", "===================")

        foreach ($config in $configs) {
            $lines += ""
            $lines += "Adapter: $($config.InterfaceAlias)"

            $ips = $config.IPv4Address |
                ForEach-Object { $_.IPAddress }
            $lines += "IPv4 Address: $($ips -join ', ')"

            $gateways = $config.IPv4DefaultGateway |
                ForEach-Object { $_.NextHop }

            $lines += "Default Gateway: $(if ($gateways) {
                $gateways -join ', '
            } else {
                'None'
            })"

            $dns = Get-DnsClientServerAddress `
                -InterfaceIndex $config.InterfaceIndex `
                -AddressFamily IPv4 `
                -ErrorAction SilentlyContinue

            $dnsIPs = $dns.ServerAddresses
            $lines += "DNS Servers: $(if ($dnsIPs) {
                $dnsIPs -join ', '
            } else {
                'None listed'
            })"
        }

        $outputBox.Text = $lines -join "`r`n"
        $status.Text = "Network information loaded."
    }
    catch {
        $outputBox.Text = "Network query failed:`r`n$($_.Exception.Message)"
        $status.Text = "Network query failed."
    }
})

# DNS lookup
$dnsButton.Add_Click({
    $target = $pingInput.Text.Trim()

    if ([string]::IsNullOrWhiteSpace($target)) {
        $outputBox.Text = "Enter a hostname or IP address first."
        $status.Text = "DNS lookup cancelled: no target entered."
        return
    }

    $script:targetProfile.OriginalTarget = $target
    $script:targetProfile.DnsStatus = "Resolving..."
    Update-TargetProfile

    $parsedIP = $null
    $isIP = [System.Net.IPAddress]::TryParse(
        $target, [ref]$parsedIP)

    $lookupType = if ($isIP) {
        "Reverse lookup (PTR)"
    } else {
        "Forward lookup"
    }

    try {
        $entry = [System.Net.Dns]::GetHostEntry($target)

        $lines = @(
            "DNS LOOKUP"
            "==========="
            "Target: $target"
            "Lookup type: $lookupType"
            "Resolved name: $($entry.HostName)"
        )

        if ($entry.Aliases -and $entry.Aliases.Count -gt 0) {
            $lines += "Aliases: $($entry.Aliases -join ', ')"
        }

        $addresses = @(
            $entry.AddressList |
                ForEach-Object { $_.IPAddressToString } |
                Sort-Object -Unique
        )

        $script:targetProfile.OriginalTarget = $target
        $script:targetProfile.Addresses = @($addresses)
        $script:targetProfile.DnsStatus = "Resolved"
        Update-TargetProfile

        $lines += ""
        $lines += "Resolved addresses:"

        if ($addresses.Count -gt 0) {
            foreach ($address in $addresses) {
                $lines += "  $address"
            }
        }
        else {
            $lines += "  No addresses returned."
        }

        $outputBox.Text = $lines -join "`r`n"
        $status.Text = "DNS lookup completed for $target."
    }
    catch {
        $message = $_.Exception.GetBaseException().Message
        $script:targetProfile.OriginalTarget = $target
        $script:targetProfile.DnsStatus = "Failed"
        $script:targetProfile.Addresses = @()
        Update-TargetProfile

        $outputBox.Text = @(
            "DNS LOOKUP"
            "==========="
            "Target: $target"
            "Lookup type: $lookupType"
            ""
            "Lookup failed: $message"
        ) -join "`r`n"

        $status.Text = "DNS lookup failed for $target."
    }
})

# Shared ping state.
# Each Ping object belongs to one run.
$script:pingState = @{
    Active = $false
    Continuous = $false
    StopRequested = $false
    Cancelled = $false
    InFlight = $false
    Target = ""
    Requested = 0
    Sent = 0
    Received = 0
    TotalTime = 0L
    TimeCount = 0
    PendingLines = New-Object 'System.Collections.Generic.Queue[string]'
    SyncRoot = New-Object object
    PingObject = $null
}

# Ping completion callback.
# Updates state only; UI updates happen on the UI thread.
$script:pingCompletedHandler =
    [System.Net.NetworkInformation.PingCompletedEventHandler]{
    param($sourceControl, $asyncEventArgs)

    $state = $script:pingState

    # Ignore late callbacks from an earlier Ping object.
    if ($null -eq $state -or
        $null -eq $state.PingObject -or
        -not [object]::ReferenceEquals($state.PingObject, $sourceControl)) {
        return
    }

    [System.Threading.Monitor]::Enter($state.SyncRoot)
    try {
        $state.InFlight = $false

        if ($asyncEventArgs.Cancelled) {
            $state.Cancelled = $true
        }
        elseif ($asyncEventArgs.Error) {
            $state.PendingLines.Enqueue(
                "Ping error: $($asyncEventArgs.Error.Message)")
        }
        elseif ($asyncEventArgs.Reply -and
            $asyncEventArgs.Reply.Status -eq 'Success') {

            $reply = $asyncEventArgs.Reply
            $state.Received++

            $time = [int]$reply.RoundtripTime
            $ttl = if ($reply.Options) {
                $reply.Options.Ttl
            } else {
                'n/a'
            }

            $state.TotalTime += $time
            $state.TimeCount++

            $state.PendingLines.Enqueue(
                "Reply from $($reply.Address): time=${time}ms TTL=$ttl")
        }
        else {
            $replyStatus = if ($asyncEventArgs.Reply) {
                $asyncEventArgs.Reply.Status
            } else {
                'No reply'
            }

            $state.PendingLines.Enqueue(
                "Request failed: $replyStatus")
        }
    }
    finally {
        [System.Threading.Monitor]::Exit($state.SyncRoot)
    }
}

# Ping summary
function Write-PingSummary {
    param(
        [Parameter(Mandatory = $true)] $State,
        [Parameter(Mandatory = $true)]
        [ValidateSet('stopped', 'complete')]
        [string] $Verb
    )

    $lost = $State.Sent - $State.Received

    $loss = if ($State.Sent -gt 0) {
        [math]::Round(($lost / $State.Sent) * 100, 1)
    } else {
        0
    }

    $outputBox.AppendText("`r`nPING STATISTICS`r`n")
    $outputBox.AppendText(
        "Sent = $($State.Sent), Received = $($State.Received), " +
        "Lost = $lost ($loss% loss)`r`n")

    if ($State.TimeCount -gt 0) {
        $average = [math]::Round(
            ($State.TotalTime / $State.TimeCount), 2)

        $outputBox.AppendText(
            "Average response time = ${average}ms`r`n")
    }

    $outputBox.AppendText(
        "RESULT: $(if ($State.Received -gt 0) {
            'RESPONDING'
        } else {
            'NO REPLIES'
        })`r`n")

    $resultLabel = if ($State.Received -gt 0) { "RESPONDING" } else { "NO REPLIES" }
    $script:targetProfile.OriginalTarget = $State.Target
    $script:targetProfile.PingStatus = "$resultLabel ($($State.Received)/$($State.Sent))"
    Update-TargetProfile

    $status.Text = "Ping ${Verb}: $($State.Received)/$($State.Sent) replies received."
}

# Packet count
$countLabel = New-Object System.Windows.Forms.Label
$countLabel.Text = "Packets:"
$countLabel.Location = New-Object System.Drawing.Point(0, 51)
$countLabel.Size = New-Object System.Drawing.Size(65, 25)
$countLabel.TextAlign = "MiddleLeft"
$utilityPanel.Controls.Add($countLabel)

$countInput = New-Object System.Windows.Forms.NumericUpDown
$countInput.Location = New-Object System.Drawing.Point(70, 49)
$countInput.Size = New-Object System.Drawing.Size(70, 28)
$countInput.Minimum = 1
$countInput.Maximum = 100
$countInput.Value = 4
$utilityPanel.Controls.Add($countInput)

# Continuous ping toggle
$continuousCheck = New-Object System.Windows.Forms.CheckBox
$continuousCheck.Text = "Continuous"
$continuousCheck.Location = New-Object System.Drawing.Point(155, 49)
$continuousCheck.Size = New-Object System.Drawing.Size(115, 28)
$continuousCheck.Checked = $false
$utilityPanel.Controls.Add($continuousCheck)

$continuousCheck.Add_CheckedChanged({
    $countInput.Enabled = -not $continuousCheck.Checked

    # Unchecking Continuous requests a clean stop.
    if (-not $continuousCheck.Checked -and
        $script:pingState.Active -and
        $script:pingState.Continuous) {

        $script:pingState.StopRequested = $true
        $status.Text = "Stopping continuous ping..."

        if ($script:pingState.PingObject) {
            try {
                $script:pingState.PingObject.SendAsyncCancel()
            } catch {}
        }
    }
})

# Ping UI timer
$pingTimer = New-Object System.Windows.Forms.Timer
$pingTimer.Interval = 1000

$pingTimer.Add_Tick({
    $state = $script:pingState
    $newLines = @()
    $inFlight = $false
    $cancelled = $false

    [System.Threading.Monitor]::Enter($state.SyncRoot)
    try {
        while ($state.PendingLines.Count -gt 0) {
            $newLines += $state.PendingLines.Dequeue()
        }

        $inFlight = $state.InFlight
        $cancelled = $state.Cancelled
    }
    finally {
        [System.Threading.Monitor]::Exit($state.SyncRoot)
    }

    foreach ($line in $newLines) {
        $outputBox.AppendText($line + "`r`n")
    }

    # Bound visible output during continuous runs.
    if ($outputBox.Lines.Count -gt 500) {
        $outputBox.Lines = @(
            $outputBox.Lines | Select-Object -Last 500)
    }

    $outputBox.SelectionStart = $outputBox.TextLength
    $outputBox.ScrollToCaret()

    if (-not $state.Active) {
        $pingTimer.Stop()
        return
    }

    # Finish a requested stop after the outstanding request completes.
    if (($state.StopRequested -or $cancelled) -and -not $inFlight) {
        $pingTimer.Stop()
        $state.Active = $false
        $state.StopRequested = $false
        $state.Cancelled = $false
        $pingButton.Text = "Ping"

        Write-PingSummary -State $state -Verb "stopped"

        if ($state.PingObject) {
            try { $state.PingObject.Dispose() } catch {}
        }

        $state.PingObject = $null
        return
    }

    # Start the next request when the previous one is finished.
    if (-not $inFlight -and
        -not $state.StopRequested -and
        ($state.Continuous -or $state.Sent -lt $state.Requested)) {

        try {
            [System.Threading.Monitor]::Enter($state.SyncRoot)
            try {
                $state.Sent++
                $sequence = $state.Sent
                $state.InFlight = $true
            }
            finally {
                [System.Threading.Monitor]::Exit($state.SyncRoot)
            }

            $state.PingObject.SendAsync($state.Target, $sequence)
        }
        catch {
            [System.Threading.Monitor]::Enter($state.SyncRoot)
            try {
                $state.InFlight = $false
                $state.PendingLines.Enqueue(
                    "Ping error: $($_.Exception.Message)")
                $state.StopRequested = $true
            }
            finally {
                [System.Threading.Monitor]::Exit($state.SyncRoot)
            }
        }
    }
    elseif (-not $inFlight -and
        -not $state.Continuous -and
        $state.Sent -ge $state.Requested) {

        $pingTimer.Stop()
        $state.Active = $false
        $pingButton.Text = "Ping"

        Write-PingSummary -State $state -Verb "complete"

        if ($state.PingObject) {
            try { $state.PingObject.Dispose() } catch {}
        }

        $state.PingObject = $null
    }
    else {
        $status.Text = "Pinging $($state.Target): $($state.Received) replies received."
    }
})

# Ping button: starts a run or requests a stop.
$pingButton.Add_Click({
    $state = $script:pingState

    if ($state.Active) {
        $state.StopRequested = $true
        $status.Text = "Stopping ping..."

        if ($state.PingObject) {
            try { $state.PingObject.SendAsyncCancel() } catch {}
        }

        return
    }

    $target = $pingInput.Text.Trim()

    if ([string]::IsNullOrWhiteSpace($target)) {
        $outputBox.Text = "Enter a hostname or IP address first."
        $status.Text = "Ping cancelled: no target entered."
        return
    }

    $continuous = $continuousCheck.Checked
    $packetCount = if ($continuous) {
        0
    } else {
        [int]$countInput.Value
    }

    $state = @{
        Active = $true
        Continuous = $continuous
        StopRequested = $false
        Cancelled = $false
        InFlight = $false
        Target = $target
        Requested = $packetCount
        Sent = 0
        Received = 0
        TotalTime = 0L
        TimeCount = 0
        PendingLines = New-Object 'System.Collections.Generic.Queue[string]'
        SyncRoot = New-Object object
        PingObject = New-Object System.Net.NetworkInformation.Ping
    }

    $script:pingState = $state
    $state.PingObject.add_PingCompleted(
        $script:pingCompletedHandler)

    $outputBox.Clear()
    $outputBox.AppendText("PING: $target`r`n")
    $outputBox.AppendText(
        "Mode: $(if ($continuous) {
            'Continuous (unlimited)'
        } else {
            "$packetCount packets"
        })`r`n`r`n")

    $script:targetProfile.OriginalTarget = $target
    $script:targetProfile.PingStatus = "Running"
    Update-TargetProfile

    $pingButton.Text = "Stop Ping"
    $status.Text = "Pinging $target ..."

    # Send the first request immediately.
    try {
        [System.Threading.Monitor]::Enter($state.SyncRoot)
        try {
            $state.Sent = 1
            $state.InFlight = $true
        }
        finally {
            [System.Threading.Monitor]::Exit($state.SyncRoot)
        }

        $state.PingObject.SendAsync($target, 1)
        $pingTimer.Start()
    }
    catch {
        $state.Active = $false
        $pingButton.Text = "Ping"
        $script:targetProfile.PingStatus = "Failed to start"
        Update-TargetProfile

        $outputBox.AppendText(
            "Ping failed to start: $($_.Exception.Message)`r`n")

        $status.Text = "Ping failed to start."

        try { $state.PingObject.Dispose() } catch {}
        $state.PingObject = $null
    }
})

# Administration workspace: console selector, active-console context, and hosted MMC surface.
# MMC hosting remains best-effort because arbitrary MMC embedding is not officially supported.
$script:mmcProcess = $null
$script:mmcWindowHandle = [IntPtr]::Zero
$script:mmcCurrentSnapIn = $null
$script:consoleButtons = @{}

$adminPanel = New-Object System.Windows.Forms.Panel
$adminPanel.Location = New-Object System.Drawing.Point(24, 110)
$adminPanel.Size = New-Object System.Drawing.Size(800, 500)
$adminPanel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$adminPanel.Visible = $false
$adminPanel.BackColor = [System.Drawing.Color]::Transparent
$content.Controls.Add($adminPanel)

$adminIntro = New-Object System.Windows.Forms.Label
$adminIntro.Text = "WINDOWS ADMINISTRATION"
$adminIntro.Location = New-Object System.Drawing.Point(0, 0)
$adminIntro.Size = New-Object System.Drawing.Size(760, 22)
$adminIntro.ForeColor = [System.Drawing.Color]::FromArgb(83, 101, 125)
$adminIntro.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$adminPanel.Controls.Add($adminIntro)

$adminHint = New-Object System.Windows.Forms.Label
$adminHint.Text = "Choose a management console. The console runs with your current Windows permissions."
$adminHint.Location = New-Object System.Drawing.Point(0, 24)
$adminHint.Size = New-Object System.Drawing.Size(760, 24)
$adminHint.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
$adminHint.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$adminPanel.Controls.Add($adminHint)

$consoleBar = New-Object System.Windows.Forms.FlowLayoutPanel
$consoleBar.Location = New-Object System.Drawing.Point(0, 55)
$consoleBar.Size = New-Object System.Drawing.Size(760, 52)
$consoleBar.WrapContents = $false
$consoleBar.AutoScroll = $true
$consoleBar.BackColor = [System.Drawing.Color]::White
$consoleBar.Padding = New-Object System.Windows.Forms.Padding(10, 7, 10, 5)
$adminPanel.Controls.Add($consoleBar)

$consoleHeader = New-Object System.Windows.Forms.Panel
$consoleHeader.Location = New-Object System.Drawing.Point(0, 116)
$consoleHeader.Size = New-Object System.Drawing.Size(760, 54)
$consoleHeader.BackColor = [System.Drawing.Color]::FromArgb(255, 255, 255)
$adminPanel.Controls.Add($consoleHeader)

$activeConsoleLabel = New-Object System.Windows.Forms.Label
$activeConsoleLabel.Text = "No console selected"
$activeConsoleLabel.Location = New-Object System.Drawing.Point(16, 7)
$activeConsoleLabel.Size = New-Object System.Drawing.Size(400, 23)
$activeConsoleLabel.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$activeConsoleLabel.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 11, [System.Drawing.FontStyle]::Bold)
$consoleHeader.Controls.Add($activeConsoleLabel)

$activeConsoleDetail = New-Object System.Windows.Forms.Label
$activeConsoleDetail.Text = "Select one of the consoles above to load its management interface."
$activeConsoleDetail.Location = New-Object System.Drawing.Point(17, 30)
$activeConsoleDetail.Size = New-Object System.Drawing.Size(720, 18)
$activeConsoleDetail.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
$activeConsoleDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$activeConsoleDetail.AutoEllipsis = $true
$consoleHeader.Controls.Add($activeConsoleDetail)

$mmcHost = New-Object System.Windows.Forms.Panel
$mmcHost.Location = New-Object System.Drawing.Point(0, 176)
$mmcHost.Size = New-Object System.Drawing.Size(760, 270)
$mmcHost.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$mmcHost.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
$mmcHost.BackColor = [System.Drawing.Color]::White
$adminPanel.Controls.Add($mmcHost)

$mmcPlaceholder = New-Object System.Windows.Forms.Label
$mmcPlaceholder.Text = "ADMINISTRATION CONSOLE`r`n`r`nSelect DHCP, Active Directory, or Print Management above."
$mmcPlaceholder.Dock = "Fill"
$mmcPlaceholder.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
$mmcPlaceholder.ForeColor = [System.Drawing.Color]::FromArgb(135, 148, 166)
$mmcPlaceholder.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$mmcHost.Controls.Add($mmcPlaceholder)

$adminStatusPanel = New-Object System.Windows.Forms.Panel
$adminStatusPanel.Location = New-Object System.Drawing.Point(0, 454)
$adminStatusPanel.Size = New-Object System.Drawing.Size(760, 30)
$adminStatusPanel.BackColor = [System.Drawing.Color]::FromArgb(232, 238, 246)
$adminPanel.Controls.Add($adminStatusPanel)

$adminStatus = New-Object System.Windows.Forms.Label
$adminStatus.Text = "READY  |  No server changes are made automatically."
$adminStatus.Location = New-Object System.Drawing.Point(10, 0)
$adminStatus.Size = New-Object System.Drawing.Size(740, 30)
$adminStatus.TextAlign = "MiddleLeft"
$adminStatus.ForeColor = [System.Drawing.Color]::FromArgb(75, 91, 112)
$adminStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
$adminStatus.AutoEllipsis = $true
$adminStatusPanel.Controls.Add($adminStatus)

$consoleItems = @(
    @{ Title = "DHCP"; SnapIn = "dhcpmgmt.msc"; Detail = "Manage DHCP servers, scopes, leases, and reservations." },
    @{ Title = "Active Directory"; SnapIn = "dsa.msc"; Detail = "Manage directory users, groups, computers, and OUs." },
    @{ Title = "Print Management"; SnapIn = "printmanagement.msc"; Detail = "Manage print servers, queues, drivers, and printers." }
)

function Set-ActiveConsoleButton {
    param([string]$SnapInName)
    foreach ($key in $script:consoleButtons.Keys) {
        $consoleButton = $script:consoleButtons[$key]
        if ($key -eq $SnapInName) {
            $consoleButton.BackColor = [System.Drawing.Color]::FromArgb(48, 105, 177)
            $consoleButton.ForeColor = [System.Drawing.Color]::White
            $consoleButton.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(48, 105, 177)
        } else {
            $consoleButton.BackColor = [System.Drawing.Color]::FromArgb(245, 247, 250)
            $consoleButton.ForeColor = [System.Drawing.Color]::FromArgb(42, 58, 80)
            $consoleButton.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(215, 223, 233)
        }
    }
}

function Stop-HostedMmc {
    if ($script:mmcProcess -and -not $script:mmcProcess.HasExited) {
        try { $script:mmcProcess.CloseMainWindow() | Out-Null } catch {}
        Start-Sleep -Milliseconds 250
        try {
            if (-not $script:mmcProcess.HasExited) { $script:mmcProcess.Kill() }
        } catch {}
    }
    $script:mmcProcess = $null
    $script:mmcWindowHandle = [IntPtr]::Zero
    $script:mmcCurrentSnapIn = $null
    try {
        $mmcHost.Controls.Clear()
        $mmcHost.Controls.Add($mmcPlaceholder)
        $mmcPlaceholder.Visible = $true
    } catch {}
}

function Set-HostedMmcBounds {
    if ($script:mmcWindowHandle -ne [IntPtr]::Zero -and $mmcHost.ClientSize.Width -gt 0 -and $mmcHost.ClientSize.Height -gt 0) {
        [void][ShellOpsNativeWindowV2]::SetWindowPos(
            $script:mmcWindowHandle, [IntPtr]::Zero, 0, 0,
            $mmcHost.ClientSize.Width, $mmcHost.ClientSize.Height,
            ([ShellOpsNativeWindowV2]::SWP_NOZORDER -bor [ShellOpsNativeWindowV2]::SWP_NOACTIVATE))
    }
}
$mmcHost.Add_Resize({ Set-HostedMmcBounds })


function Start-HostedMmc {
    param([Parameter(Mandatory=$true)][string]$SnapInName)

    Stop-HostedMmc

    $candidates = @(
        (Join-Path $env:WINDIR ("System32\" + $SnapInName)),
        (Join-Path $env:WINDIR ("SysWOW64\" + $SnapInName)),
        (Join-Path $env:WINDIR ("Sysnative\" + $SnapInName))
    )

    $snapInPath = $candidates |
        Where-Object { Test-Path -LiteralPath $_ } |
        Select-Object -First 1

    $mmcPath = Join-Path $env:WINDIR "System32\mmc.exe"

    if (-not $snapInPath) {
        $adminStatus.Text = "$SnapInName was not found. The matching RSAT/Windows feature may not be installed."
        return
    }

    $oldStyle = $null
    $handle = [IntPtr]::Zero

    try {
        # Ensure the WinForms host has a real HWND before launching MMC.
        $hostHandle = $mmcHost.Handle
        if ($hostHandle -eq [IntPtr]::Zero) {
            throw "The ShellOps MMC host panel does not have a valid window handle."
        }

        $proc = Start-Process `
            -FilePath $mmcPath `
            -ArgumentList @("`"$snapInPath`"") `
            -PassThru `
            -ErrorAction Stop

        $script:mmcProcess = $proc
        $script:mmcWindowHandle = [IntPtr]::Zero
        $script:mmcCurrentSnapIn = $SnapInName

        # MMC's MainWindowHandle can be late or temporarily unavailable.
        # Poll both Process.MainWindowHandle and the native top-level window list.
        $deadline = (Get-Date).AddSeconds(20)
        do {
            Start-Sleep -Milliseconds 200
            try {
                $proc.Refresh()
                $handle = $proc.MainWindowHandle
            } catch {
                $handle = [IntPtr]::Zero
            }

            if ($handle -eq [IntPtr]::Zero) {
                $handle = [ShellOpsNativeWindowV2]::FindTopLevelWindowForProcess($proc.Id)
            }
        } while (
            $handle -eq [IntPtr]::Zero -and
            (Get-Date) -lt $deadline -and
            -not $proc.HasExited
        )

        if ($handle -eq [IntPtr]::Zero) {
            throw "MMC started, but no visible main window was found for process ID $($proc.Id) within 20 seconds."
        }

        $script:mmcWindowHandle = $handle

        # Convert the top-level MMC window into a child of the ShellOps panel.
        $oldStyle = [ShellOpsNativeWindowV2]::GetStyle($handle)
        $removeStyle = [ShellOpsNativeWindowV2]::WS_POPUP -bor
            [ShellOpsNativeWindowV2]::WS_CAPTION -bor
            [ShellOpsNativeWindowV2]::WS_THICKFRAME -bor
            [ShellOpsNativeWindowV2]::WS_SYSMENU -bor
            [ShellOpsNativeWindowV2]::WS_MINIMIZEBOX -bor
            [ShellOpsNativeWindowV2]::WS_MAXIMIZEBOX
        $newStyle = ($oldStyle -band (-bnot $removeStyle)) -bor
            [ShellOpsNativeWindowV2]::WS_CHILD
        [ShellOpsNativeWindowV2]::SetStyle($handle, $newStyle)

        $parentError = 0
        [void][ShellOpsNativeWindowV2]::SetParentChecked($handle, $hostHandle, [ref]$parentError)
        if ($parentError -ne 0) {
            throw "Windows SetParent failed with error $parentError."
        }

        $actualParent = [ShellOpsNativeWindowV2]::GetParent($handle)
        if ($actualParent -ne $hostHandle) {
            throw "Windows did not assign the MMC window to the ShellOps host panel."
        }

        $positioned = [ShellOpsNativeWindowV2]::SetWindowPos(
            $handle,
            [IntPtr]::Zero,
            0,
            0,
            $mmcHost.ClientSize.Width,
            $mmcHost.ClientSize.Height,
            ([ShellOpsNativeWindowV2]::SWP_NOZORDER -bor
             [ShellOpsNativeWindowV2]::SWP_NOACTIVATE -bor
             [ShellOpsNativeWindowV2]::SWP_FRAMECHANGED)
        )

        if (-not $positioned) {
            $positionError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            throw "Windows SetWindowPos failed with error $positionError."
        }

        [void][ShellOpsNativeWindowV2]::ShowWindow($handle, [ShellOpsNativeWindowV2]::SW_SHOW)
        Set-HostedMmcBounds

        $selectedConsole = $consoleItems |
            Where-Object { $_.SnapIn -eq $SnapInName } |
            Select-Object -First 1
        if ($selectedConsole) {
            $activeConsoleLabel.Text = $selectedConsole.Title
            $activeConsoleDetail.Text = $selectedConsole.Detail
        } else {
            $activeConsoleLabel.Text = $SnapInName
            $activeConsoleDetail.Text = "Management console loaded inside ShellOps."
        }
        $mmcHost.Controls.Remove($mmcPlaceholder)
        $adminStatus.Text = "EMBEDDED  |  $SnapInName is hosted inside ShellOps."
    }
    catch {
        # If embedding failed after changing the style, restore the normal
        # top-level appearance so the console remains usable for diagnosis.
        if ($handle -ne [IntPtr]::Zero -and $null -ne $oldStyle) {
            try {
                [ShellOpsNativeWindowV2]::SetStyle($handle, [long]$oldStyle)
                [void][ShellOpsNativeWindowV2]::SetWindowPos(
                    $handle, [IntPtr]::Zero, 0, 0, 0, 0,
                    ([ShellOpsNativeWindowV2]::SWP_NOZORDER -bor
                     [ShellOpsNativeWindowV2]::SWP_NOACTIVATE -bor
                     [ShellOpsNativeWindowV2]::SWP_FRAMECHANGED)
                )
                [void][ShellOpsNativeWindowV2]::ShowWindow($handle, [ShellOpsNativeWindowV2]::SW_SHOW)
            } catch {}
        }
        $mmcPlaceholder.Visible = $true
        $adminStatus.Text = "MMC embedding failed: $($_.Exception.GetBaseException().Message)"
    }
}

foreach ($item in $consoleItems) {
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $item.Title
    $btn.Tag = $item.SnapIn
    $btn.Size = New-Object System.Drawing.Size(184, 36)
    $btn.Margin = New-Object System.Windows.Forms.Padding(0, 0, 9, 0)
    $btn.FlatStyle = "Flat"
    $btn.FlatAppearance.BorderSize = 1
    $btn.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(215, 223, 233)
    $btn.BackColor = [System.Drawing.Color]::FromArgb(245, 247, 250)
    $btn.ForeColor = [System.Drawing.Color]::FromArgb(42, 58, 80)
    $btn.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9, [System.Drawing.FontStyle]::Bold)
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    $btn.Add_Click({ Start-HostedMmc -SnapInName ([string]$this.Tag) })
    $script:consoleButtons[$item.SnapIn] = $btn
    $consoleBar.Controls.Add($btn)
}

function New-WorkspaceLandingPage {
    param(
        [string]$Eyebrow,
        [string]$Summary,
        [array]$Cards,
        [string]$FooterText
    )

    $page = New-Object System.Windows.Forms.Panel
    $page.Location = New-Object System.Drawing.Point(24, 110)
    $page.Size = New-Object System.Drawing.Size(800, 500)
    $page.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
        [System.Windows.Forms.AnchorStyles]::Bottom -bor
        [System.Windows.Forms.AnchorStyles]::Left -bor
        [System.Windows.Forms.AnchorStyles]::Right
    $page.Visible = $false
    $page.BackColor = [System.Drawing.Color]::Transparent

    $eyebrowLabel = New-Object System.Windows.Forms.Label
    $eyebrowLabel.Text = $Eyebrow.ToUpperInvariant()
    $eyebrowLabel.Location = New-Object System.Drawing.Point(0, 0)
    $eyebrowLabel.Size = New-Object System.Drawing.Size(760, 22)
    $eyebrowLabel.ForeColor = [System.Drawing.Color]::FromArgb(83, 101, 125)
    $eyebrowLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $page.Controls.Add($eyebrowLabel)

    $summaryLabel = New-Object System.Windows.Forms.Label
    $summaryLabel.Text = $Summary
    $summaryLabel.Location = New-Object System.Drawing.Point(0, 25)
    $summaryLabel.Size = New-Object System.Drawing.Size(760, 38)
    $summaryLabel.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
    $summaryLabel.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $summaryLabel.AutoEllipsis = $true
    $page.Controls.Add($summaryLabel)

    $cardFlow = New-Object System.Windows.Forms.FlowLayoutPanel
    $cardFlow.Location = New-Object System.Drawing.Point(0, 76)
    $cardFlow.Size = New-Object System.Drawing.Size(780, 330)
    $cardFlow.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
        [System.Windows.Forms.AnchorStyles]::Left -bor
        [System.Windows.Forms.AnchorStyles]::Right
    $cardFlow.FlowDirection = [System.Windows.Forms.FlowDirection]::LeftToRight
    $cardFlow.WrapContents = $true
    $cardFlow.AutoScroll = $true
    $cardFlow.Padding = New-Object System.Windows.Forms.Padding(0, 0, 4, 4)
    $cardFlow.BackColor = [System.Drawing.Color]::Transparent
    $page.Controls.Add($cardFlow)

    foreach ($cardInfo in $Cards) {
        $card = New-Object System.Windows.Forms.Panel
        $card.Size = New-Object System.Drawing.Size(238, 146)
        $card.Margin = New-Object System.Windows.Forms.Padding(0, 0, 14, 14)
        $card.BackColor = [System.Drawing.Color]::White
        $card.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle

        $cardStatus = New-Object System.Windows.Forms.Label
        $cardStatus.Text = [string]$cardInfo.Status
        $cardStatus.Location = New-Object System.Drawing.Point(14, 12)
        $cardStatus.Size = New-Object System.Drawing.Size(205, 18)
        $cardStatus.ForeColor = [System.Drawing.Color]::FromArgb(145, 112, 62)
        $cardStatus.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
        $card.Controls.Add($cardStatus)

        $cardTitle = New-Object System.Windows.Forms.Label
        $cardTitle.Text = [string]$cardInfo.Title
        $cardTitle.Location = New-Object System.Drawing.Point(14, 38)
        $cardTitle.Size = New-Object System.Drawing.Size(205, 25)
        $cardTitle.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
        $cardTitle.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 11, [System.Drawing.FontStyle]::Bold)
        $card.Controls.Add($cardTitle)

        $cardDetail = New-Object System.Windows.Forms.Label
        $cardDetail.Text = [string]$cardInfo.Detail
        $cardDetail.Location = New-Object System.Drawing.Point(14, 68)
        $cardDetail.Size = New-Object System.Drawing.Size(205, 62)
        $cardDetail.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
        $cardDetail.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
        $cardDetail.AutoEllipsis = $true
        $card.Controls.Add($cardDetail)

        $cardFlow.Controls.Add($card)
    }

    $footer = New-Object System.Windows.Forms.Panel
    $footer.Location = New-Object System.Drawing.Point(0, 420)
    $footer.Size = New-Object System.Drawing.Size(780, 58)
    $footer.Anchor = [System.Windows.Forms.AnchorStyles]::Left -bor
        [System.Windows.Forms.AnchorStyles]::Right -bor
        [System.Windows.Forms.AnchorStyles]::Bottom
    $footer.BackColor = [System.Drawing.Color]::FromArgb(232, 238, 246)
    $page.Controls.Add($footer)

    $footerLabel = New-Object System.Windows.Forms.Label
    $footerLabel.Text = $FooterText
    $footerLabel.Location = New-Object System.Drawing.Point(14, 8)
    $footerLabel.Size = New-Object System.Drawing.Size(748, 42)
    $footerLabel.ForeColor = [System.Drawing.Color]::FromArgb(75, 91, 112)
    $footerLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8.5)
    $footerLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
    $footerLabel.AutoEllipsis = $true
    $footer.Controls.Add($footerLabel)

    return $page
}


# ServiceDesk read-only workspace.
# API calls are isolated in the optional ShellOps ServiceDesk module; credentials remain DPAPI-protected.
$serviceDeskPanel = New-Object System.Windows.Forms.Panel
$serviceDeskPanel.Location = New-Object System.Drawing.Point(24, 110)
$serviceDeskPanel.Size = New-Object System.Drawing.Size(800, 500)
$serviceDeskPanel.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$serviceDeskPanel.Visible = $false
$serviceDeskPanel.BackColor = [System.Drawing.Color]::Transparent
$content.Controls.Add($serviceDeskPanel)

# Two-row toolbar. Row 1: status / connection actions / copy / filter.
# Row 2: request lookup / paging / page-size.
$sdTop = New-Object System.Windows.Forms.Panel
$sdTop.Location = New-Object System.Drawing.Point(0, 0)
$sdTop.Size = New-Object System.Drawing.Size(780, 78)
$sdTop.BackColor = [System.Drawing.Color]::FromArgb(246, 248, 251)
$sdTop.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
$serviceDeskPanel.Controls.Add($sdTop)

# --- Row 1 ---
$sdConnectionLabel = New-Object System.Windows.Forms.Label
$sdConnectionLabel.Text = "NOT CHECKED"
$sdConnectionLabel.Location = New-Object System.Drawing.Point(0, 6)
$sdConnectionLabel.Size = New-Object System.Drawing.Size(120, 25)
$sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
$sdConnectionLabel.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 8.5, [System.Drawing.FontStyle]::Bold)
$sdTop.Controls.Add($sdConnectionLabel)

$sdRefreshButton = New-Object System.Windows.Forms.Button
$sdRefreshButton.Text = "Refresh"
$sdRefreshButton.Location = New-Object System.Drawing.Point(125, 4)
$sdRefreshButton.Size = New-Object System.Drawing.Size(78, 30)
$sdRefreshButton.FlatStyle = "Flat"
$sdRefreshButton.FlatAppearance.BorderSize = 0
$sdRefreshButton.BackColor = [System.Drawing.Color]::FromArgb(37, 99, 160)
$sdRefreshButton.ForeColor = [System.Drawing.Color]::White
$sdTop.Controls.Add($sdRefreshButton)

$sdCredButton = New-Object System.Windows.Forms.Button
$sdCredButton.Text = "Credential…"
$sdCredButton.Location = New-Object System.Drawing.Point(208, 4)
$sdCredButton.Size = New-Object System.Drawing.Size(92, 30)
$sdCredButton.FlatStyle = "Flat"
$sdCredButton.FlatAppearance.BorderSize = 0
$sdCredButton.BackColor = [System.Drawing.Color]::FromArgb(229, 235, 243)
$sdCredButton.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdTop.Controls.Add($sdCredButton)

$sdCopyButton = New-Object System.Windows.Forms.Button
$sdCopyButton.Text = "Copy Details"
$sdCopyButton.Location = New-Object System.Drawing.Point(305, 4)
$sdCopyButton.Size = New-Object System.Drawing.Size(110, 30)
$sdCopyButton.FlatStyle = "Flat"
$sdCopyButton.FlatAppearance.BorderSize = 0
$sdCopyButton.BackColor = [System.Drawing.Color]::FromArgb(229, 235, 243)
$sdCopyButton.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdTop.Controls.Add($sdCopyButton)

$sdFilter = New-Object System.Windows.Forms.TextBox
$sdFilter.Location = New-Object System.Drawing.Point(420, 6)
$sdFilter.Size = New-Object System.Drawing.Size(190, 26)
$sdTop.Controls.Add($sdFilter)

# --- Row 2 ---
$sdLookupLabel = New-Object System.Windows.Forms.Label
$sdLookupLabel.Text = "Request ID"
$sdLookupLabel.Location = New-Object System.Drawing.Point(0, 52)
$sdLookupLabel.Size = New-Object System.Drawing.Size(70, 22)
$sdLookupLabel.ForeColor = [System.Drawing.Color]::FromArgb(75, 91, 112)
$sdTop.Controls.Add($sdLookupLabel)

$sdRequestId = New-Object System.Windows.Forms.TextBox
$sdRequestId.Location = New-Object System.Drawing.Point(72, 48)
$sdRequestId.Size = New-Object System.Drawing.Size(90, 26)
$sdTop.Controls.Add($sdRequestId)

$sdLookupButton = New-Object System.Windows.Forms.Button
$sdLookupButton.Text = "Open"
$sdLookupButton.Location = New-Object System.Drawing.Point(168, 46)
$sdLookupButton.Size = New-Object System.Drawing.Size(72, 30)
$sdLookupButton.FlatStyle = "Flat"
$sdLookupButton.FlatAppearance.BorderSize = 0
$sdLookupButton.BackColor = [System.Drawing.Color]::FromArgb(229, 235, 243)
$sdLookupButton.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdTop.Controls.Add($sdLookupButton)

$sdPrevButton = New-Object System.Windows.Forms.Button
$sdPrevButton.Text = "◀ Prev"
$sdPrevButton.Location = New-Object System.Drawing.Point(246, 46)
$sdPrevButton.Size = New-Object System.Drawing.Size(62, 30)
$sdPrevButton.Enabled = $false
$sdPrevButton.FlatStyle = "Flat"
$sdPrevButton.FlatAppearance.BorderSize = 0
$sdPrevButton.BackColor = [System.Drawing.Color]::FromArgb(229, 235, 243)
$sdPrevButton.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdTop.Controls.Add($sdPrevButton)

$sdNextButton = New-Object System.Windows.Forms.Button
$sdNextButton.Text = "Next ▶"
$sdNextButton.Location = New-Object System.Drawing.Point(312, 46)
$sdNextButton.Size = New-Object System.Drawing.Size(68, 30)
$sdNextButton.Enabled = $false
$sdNextButton.FlatStyle = "Flat"
$sdNextButton.FlatAppearance.BorderSize = 0
$sdNextButton.BackColor = [System.Drawing.Color]::FromArgb(229, 235, 243)
$sdNextButton.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdTop.Controls.Add($sdNextButton)

$sdRowsLabel = New-Object System.Windows.Forms.Label
$sdRowsLabel.Text = "Load"
$sdRowsLabel.Location = New-Object System.Drawing.Point(386, 52)
$sdRowsLabel.Size = New-Object System.Drawing.Size(38, 22)
$sdRowsLabel.ForeColor = [System.Drawing.Color]::FromArgb(75, 91, 112)
$sdTop.Controls.Add($sdRowsLabel)

$sdRowCount = New-Object System.Windows.Forms.ComboBox
$sdRowCount.Location = New-Object System.Drawing.Point(426, 48)
$sdRowCount.Size = New-Object System.Drawing.Size(72, 26)
$sdRowCount.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
[void]$sdRowCount.Items.AddRange([object[]]@("25", "50", "100"))
$sdRowCount.SelectedIndex = 0
$sdTop.Controls.Add($sdRowCount)

$sdGrid = New-Object System.Windows.Forms.DataGridView
$sdGrid.Location = New-Object System.Drawing.Point(0, 84)
$sdGrid.Size = New-Object System.Drawing.Size(780, 174)
$sdGrid.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor
    [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$sdGrid.ReadOnly = $true
$sdGrid.AllowUserToAddRows = $false
$sdGrid.AllowUserToDeleteRows = $false
$sdGrid.AllowUserToResizeRows = $false
$sdGrid.MultiSelect = $false
$sdGrid.SelectionMode = "FullRowSelect"
$sdGrid.AutoSizeColumnsMode = "Fill"
$sdGrid.RowHeadersVisible = $false
$sdGrid.BackgroundColor = [System.Drawing.Color]::White
$sdGrid.BorderStyle = "FixedSingle"
$sdGrid.Columns.Add("Id", "ID") | Out-Null
$sdGrid.Columns.Add("Subject", "Subject") | Out-Null
$sdGrid.Columns.Add("Status", "Status") | Out-Null
$sdGrid.Columns.Add("Requester", "Requester") | Out-Null
$sdGrid.Columns.Add("Technician", "Technician") | Out-Null
$sdGrid.Columns["Id"].FillWeight = 12
$sdGrid.Columns["Subject"].FillWeight = 42
$sdGrid.Columns["Status"].FillWeight = 14
$sdGrid.Columns["Requester"].FillWeight = 18
$sdGrid.Columns["Technician"].FillWeight = 18
$sdGrid.EnableHeadersVisualStyles = $false
$sdGrid.ColumnHeadersDefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(232, 238, 246)
$sdGrid.ColumnHeadersDefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(40, 55, 75)
$sdGrid.ColumnHeadersDefaultCellStyle.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9, [System.Drawing.FontStyle]::Bold)
$sdGrid.ColumnHeadersHeight = 34
$sdGrid.DefaultCellStyle.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$sdGrid.DefaultCellStyle.ForeColor = [System.Drawing.Color]::FromArgb(45, 56, 70)
$sdGrid.DefaultCellStyle.SelectionBackColor = [System.Drawing.Color]::FromArgb(215, 230, 247)
$sdGrid.DefaultCellStyle.SelectionForeColor = [System.Drawing.Color]::FromArgb(25, 45, 70)
$sdGrid.AlternatingRowsDefaultCellStyle.BackColor = [System.Drawing.Color]::FromArgb(246, 249, 252)
$sdGrid.RowTemplate.Height = 29
$sdGrid.CellBorderStyle = "SingleHorizontal"
$sdGrid.GridColor = [System.Drawing.Color]::FromArgb(229, 234, 241)
$serviceDeskPanel.Controls.Add($sdGrid)

$sdDetailsTitle = New-Object System.Windows.Forms.Label
$sdDetailsTitle.Text = "Ticket details"
$sdDetailsTitle.Location = New-Object System.Drawing.Point(0, 270)
$sdDetailsTitle.Size = New-Object System.Drawing.Size(200, 24)
$sdDetailsTitle.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 11, [System.Drawing.FontStyle]::Bold)
$sdDetailsTitle.ForeColor = [System.Drawing.Color]::FromArgb(31, 45, 66)
$sdDetailsTitle.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor [System.Windows.Forms.AnchorStyles]::Left
$serviceDeskPanel.Controls.Add($sdDetailsTitle)

$sdDetails = New-Object System.Windows.Forms.TextBox
$sdDetails.Location = New-Object System.Drawing.Point(0, 298)
$sdDetails.Size = New-Object System.Drawing.Size(780, 142)
$sdDetails.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$sdDetails.Multiline = $true
$sdDetails.ReadOnly = $true
$sdDetails.ScrollBars = "Vertical"
$sdDetails.WordWrap = $true
$sdDetails.BackColor = [System.Drawing.Color]::FromArgb(250, 251, 253)
$sdDetails.BorderStyle = "FixedSingle"
$sdDetails.Font = New-Object System.Drawing.Font("Segoe UI", 9)
$sdDetails.Text = "Select a ticket above or enter a request ID to view its details."
$serviceDeskPanel.Controls.Add($sdDetails)

$sdFooter = New-Object System.Windows.Forms.Label
$sdFooter.Text = "READ-ONLY MODE  |  Data is retrieved using your saved technician API key."
$sdFooter.Location = New-Object System.Drawing.Point(0, 476)
$sdFooter.Size = New-Object System.Drawing.Size(780, 22)
$sdFooter.Anchor = [System.Windows.Forms.AnchorStyles]::Bottom -bor
    [System.Windows.Forms.AnchorStyles]::Left -bor
    [System.Windows.Forms.AnchorStyles]::Right
$sdFooter.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
$sdFooter.Font = New-Object System.Drawing.Font("Segoe UI", 8)
$serviceDeskPanel.Controls.Add($sdFooter)

$script:sdRequests = @()
$script:sdModuleLoaded = $false
$script:sdPaging = @{ StartIndex = 1; RowCount = 25; HasMore = $false; Total = 0 }
$script:suppressSelectionChange = $false

function Get-SDValueByPath {
    param($Object, [string]$Path)

    if ($null -eq $Object -or [string]::IsNullOrWhiteSpace($Path)) { return $null }
    $current = $Object
    foreach ($part in $Path.Split('.')) {
        if ($null -eq $current) { return $null }
        $property = $current.PSObject.Properties[$part]
        if ($null -ne $property) {
            $current = $property.Value
        }
        elseif ($current -is [System.Collections.IDictionary] -and $current.Contains($part)) {
            $current = $current[$part]
        }
        else {
            return $null
        }
    }
    return $current
}

function Get-SDDisplayValue {
    param($Object, [string]$Property)

    $value = Get-SDValueByPath -Object $Object -Path $Property
    if ($null -eq $value) { return "" }
    if ($value -is [string] -or $value -is [ValueType]) { return [string]$value }

    foreach ($candidate in @('display_value', 'name', 'value')) {
        $candidateValue = Get-SDValueByPath -Object $value -Path $candidate
        if ($null -ne $candidateValue -and -not [string]::IsNullOrWhiteSpace([string]$candidateValue)) {
            return [string]$candidateValue
        }
    }
    return ""
}

function Convert-SDHtmlToText {
    param([AllowNull()][string]$Html)
    if ([string]::IsNullOrWhiteSpace($Html)) { return "" }

    $text = $Html -replace '(?i)<br\s*/?>', "`r`n"
    $text = $text -replace '(?i)</(div|p|li|tr|h[1-6])\s*>', "`r`n"
    $text = $text -replace '<[^>]+>', ''
    $text = [System.Net.WebUtility]::HtmlDecode($text)
    $text = $text -replace "`r?`n[ \t]*`r?`n[ \t]*`r?`n+", "`r`n`r`n"
    return $text.Trim()
}

function Show-SDRequestDetails {
    param($Request, [switch]$Summary)
    if (-not $Request) { return }

    $nl = [Environment]::NewLine
    $lines = @(
        "Request ID: $(Get-SDDisplayValue $Request 'id')",
        "Subject: $(Get-SDDisplayValue $Request 'subject')",
        "Status: $(Get-SDDisplayValue $Request 'status')",
        "Requester: $(Get-SDDisplayValue $Request 'requester')",
        "Requester Department: $(Get-SDDisplayValue $Request 'requester.department')",
        "Technician: $(Get-SDDisplayValue $Request 'technician')",
        "Group: $(Get-SDDisplayValue $Request 'group')",
        "Site: $(Get-SDDisplayValue $Request 'site')",
        "Department: $(Get-SDDisplayValue $Request 'department')",
        "Created: $(Get-SDDisplayValue $Request 'created_time')",
        "Assigned: $(Get-SDDisplayValue $Request 'assigned_time')",
        "Due: $(Get-SDDisplayValue $Request 'due_by_time')",
        "SLA: $(Get-SDDisplayValue $Request 'sla')",
        "Template: $(Get-SDDisplayValue $Request 'template')",
        "Service Category: $(Get-SDDisplayValue $Request 'service_category')",
        "Overdue: $(Get-SDDisplayValue $Request 'is_overdue')"
    )
    $text = $lines -join $nl

    if ($Summary) {
        $text += $nl + $nl + "Summary view. Double-click this ticket or use Open to retrieve full details."
    }
    else {
        $description = Convert-SDHtmlToText ([string](Get-SDValueByPath $Request 'description'))
        if ([string]::IsNullOrWhiteSpace($description)) { $description = "(No description returned by the API.)" }
        $text += $nl + $nl + "Description:" + $nl + $description

        $resolution = Convert-SDHtmlToText ([string](Get-SDValueByPath $Request 'resolution.content'))
        if ([string]::IsNullOrWhiteSpace($resolution)) { $resolution = "(No resolution recorded.)" }
        $text += $nl + $nl + "Resolution:" + $nl + $resolution

        $resolvedBy = Get-SDDisplayValue $Request 'resolution.submitted_by'
        $resolvedOn = Get-SDDisplayValue $Request 'resolution.submitted_on'
        if ($resolvedBy -or $resolvedOn) {
            $text += $nl + "Resolved by: $resolvedBy" + $nl + "Resolved on: $resolvedOn"
        }
    }

    $sdDetails.Text = $text
}

# Rebuilds the grid from $script:sdRequests, honoring the current filter text.
# Suppresses SelectionChanged during population to prevent a stale summary flash.
function Update-SDGrid {
    $q = $sdFilter.Text.Trim()
    $script:suppressSelectionChange = $true
    try {
        $sdGrid.Rows.Clear()
        foreach ($request in $script:sdRequests) {
            if ($q) {
                $hay = "$($request.id) $($request.subject) " +
                       "$((Get-SDDisplayValue $request 'status')) " +
                       "$((Get-SDDisplayValue $request 'requester')) " +
                       "$((Get-SDDisplayValue $request 'technician'))"
                if ($hay -notmatch [regex]::Escape($q)) { continue }
            }
            $rowIndex = $sdGrid.Rows.Add(
                [string]$request.id,
                [string]$request.subject,
                (Get-SDDisplayValue $request "status"),
                (Get-SDDisplayValue $request "requester"),
                (Get-SDDisplayValue $request "technician")
            )
            $sdGrid.Rows[$rowIndex].Tag = $request
        }
    } finally {
        $script:suppressSelectionChange = $false
    }
}

function Set-SDWorkingState {
    param([bool]$Busy, [string]$Message)
    $sdRefreshButton.Enabled = -not $Busy
    $sdLookupButton.Enabled = -not $Busy
    $sdCredButton.Enabled = -not $Busy
    $sdPrevButton.Enabled = (-not $Busy) -and ($script:sdPaging.StartIndex -gt 1)
    $sdNextButton.Enabled = (-not $Busy) -and $script:sdPaging.HasMore
    $sdConnectionLabel.Text = $Message
    if ($Busy) {
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(170, 120, 45)
        $form.Cursor = [System.Windows.Forms.Cursors]::WaitCursor
    } else {
        $form.Cursor = [System.Windows.Forms.Cursors]::Default
    }
    [System.Windows.Forms.Application]::DoEvents()
}

$sdRefreshButton.Add_Click({
    try {
        Set-SDWorkingState $true "CONNECTING..."
        if (-not $script:sdModuleLoaded) {
            $modulePath = Join-Path $PSScriptRoot "..\addons\servicedesk\ShellOps.ServiceDesk.psm1"
            if (-not (Test-Path -LiteralPath $modulePath)) {
                throw "ServiceDesk module not found: $modulePath"
            }
            Import-Module -Name $modulePath -Force -ErrorAction Stop
            $script:sdModuleLoaded = $true
        }

        $requestedRows = if ($null -ne $sdRowCount.SelectedItem) {
            [int]$sdRowCount.SelectedItem
        } else {
            25
        }
        $page = [int]$script:sdPaging.StartIndex
        $result = Get-ShellOpsServiceDeskRequests -StartIndex $page -RowCount $requestedRows
        $script:sdRequests = @($result.requests)

        $script:sdPaging.RowCount = $requestedRows
        $script:sdPaging.HasMore = [bool](Get-SDValueByPath $result 'list_info.has_more_rows')
        $script:sdPaging.Total = if ((Get-SDValueByPath $result 'list_info.total_count')) {
            [int](Get-SDValueByPath $result 'list_info.total_count')
        } else { 0 }

        Update-SDGrid

        $sdConnectionLabel.Text = "CONNECTED  |  $($script:sdRequests.Count) TICKETS"
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
        $sdDetails.Text = "Select a ticket in the list to inspect its details."

        $rangeText = if ($script:sdRequests.Count -gt 0) {
            "Showing {0:N0}–{1:N0}" -f $page, ($page + $script:sdRequests.Count - 1)
        } else {
            "No tickets on this page"
        }
        $totalText = if ($script:sdPaging.Total -gt 0) { " of $($script:sdPaging.Total) ticket(s)" } else { "" }
        $moreText = if ($script:sdPaging.HasMore) { "  More pages available." } else { "" }
        $sdFooter.Text = "READ-ONLY MODE  |  $rangeText$totalText.$moreText Double-click a row for full details."
    }
    catch {
        $sdConnectionLabel.Text = "CONNECTION ERROR"
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(180, 65, 65)
        $sdDetails.Text = $_.Exception.Message
        $sdFooter.Text = "READ-ONLY MODE  |  Last request failed; the list above may be stale."
        $script:sdRequests = @()
        $sdGrid.Rows.Clear()
    }
    finally {
        Set-SDWorkingState $false $sdConnectionLabel.Text
    }
})

$sdLookupButton.Add_Click({
    try {
        $requestId = $sdRequestId.Text.Trim()
        if ($requestId -notmatch '^\d+$') {
            throw "Enter a numeric request ID."
        }

        Set-SDWorkingState $true "LOOKING UP..."
        if (-not $script:sdModuleLoaded) {
            $modulePath = Join-Path $PSScriptRoot "..\addons\servicedesk\ShellOps.ServiceDesk.psm1"
            if (-not (Test-Path -LiteralPath $modulePath)) {
                throw "ServiceDesk module not found: $modulePath"
            }
            Import-Module -Name $modulePath -Force -ErrorAction Stop
            $script:sdModuleLoaded = $true
        }

        $result = Get-ShellOpsServiceDeskRequest -RequestId $requestId
        $request = $result.request
        if (-not $request) {
            throw "The API returned no request object for ID $requestId."
        }
        Show-SDRequestDetails $request
        $sdConnectionLabel.Text = "CONNECTED  |  REQUEST $requestId"
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
    }
    catch {
        $sdConnectionLabel.Text = "LOOKUP FAILED"
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(180, 65, 65)
        $sdDetails.Text = $_.Exception.Message
    }
    finally {
        Set-SDWorkingState $false $sdConnectionLabel.Text
    }
})

$sdPrevButton.Add_Click({
    $step = if ($null -ne $sdRowCount.SelectedItem) { [int]$sdRowCount.SelectedItem } else { 25 }
    if ($script:sdPaging.StartIndex -gt $step) {
        $script:sdPaging.StartIndex -= $step
    } else {
        $script:sdPaging.StartIndex = 1
    }
    $sdRefreshButton.PerformClick()
})

$sdNextButton.Add_Click({
    if ($script:sdPaging.HasMore) {
        $step = if ($null -ne $sdRowCount.SelectedItem) { [int]$sdRowCount.SelectedItem } else { 25 }
        $script:sdPaging.StartIndex += $step
        $sdRefreshButton.PerformClick()
    }
})

$sdCopyButton.Add_Click({
    if ([string]::IsNullOrWhiteSpace($sdDetails.Text)) {
        $status.Text = "Nothing to copy."
        return
    }
    try {
        [System.Windows.Forms.Clipboard]::SetText($sdDetails.Text)
        $status.Text = "Ticket details copied to clipboard."
    }
    catch {
        $status.Text = "Copy failed: $($_.Exception.Message)"
    }
})

$sdCredButton.Add_Click({
    $credentialForm = New-Object System.Windows.Forms.Form
    $credentialForm.Text = "ServiceDesk Credential Manager"
    $credentialForm.Size = New-Object System.Drawing.Size(510, 250)
    $credentialForm.MinimumSize = $credentialForm.Size
    $credentialForm.MaximumSize = $credentialForm.Size
    $credentialForm.StartPosition = "CenterParent"
    $credentialForm.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $credentialForm.MaximizeBox = $false
    $credentialForm.MinimizeBox = $false
    $credentialForm.ShowInTaskbar = $false
    $credentialForm.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

    $keyLabel = New-Object System.Windows.Forms.Label
    $keyLabel.Text = "Technician API key"
    $keyLabel.Location = New-Object System.Drawing.Point(18, 18)
    $keyLabel.Size = New-Object System.Drawing.Size(450, 22)
    $credentialForm.Controls.Add($keyLabel)

    $keyBox = New-Object System.Windows.Forms.TextBox
    $keyBox.Location = New-Object System.Drawing.Point(18, 45)
    $keyBox.Size = New-Object System.Drawing.Size(455, 27)
    $keyBox.UseSystemPasswordChar = $true
    $keyBox.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right
    $credentialForm.Controls.Add($keyBox)

    $showKey = New-Object System.Windows.Forms.CheckBox
    $showKey.Text = "Show key"
    $showKey.Location = New-Object System.Drawing.Point(18, 77)
    $showKey.Size = New-Object System.Drawing.Size(100, 22)
    $showKey.Add_CheckedChanged({ $keyBox.UseSystemPasswordChar = -not $showKey.Checked })
    $credentialForm.Controls.Add($showKey)

    $savedStatus = New-Object System.Windows.Forms.Label
    $savedStatus.Location = New-Object System.Drawing.Point(125, 77)
    $savedStatus.Size = New-Object System.Drawing.Size(345, 22)
    $savedStatus.ForeColor = [System.Drawing.Color]::FromArgb(90, 106, 128)
    $credentialForm.Controls.Add($savedStatus)

    $dialogStatus = New-Object System.Windows.Forms.Label
    $dialogStatus.Location = New-Object System.Drawing.Point(18, 108)
    $dialogStatus.Size = New-Object System.Drawing.Size(455, 34)
    $dialogStatus.ForeColor = [System.Drawing.Color]::FromArgb(90, 106, 128)
    $dialogStatus.Text = "Enter a key to test or save. The key is never displayed after this window closes."
    $credentialForm.Controls.Add($dialogStatus)

    $testButton = New-Object System.Windows.Forms.Button
    $testButton.Text = "Test Connection"
    $testButton.Location = New-Object System.Drawing.Point(18, 157)
    $testButton.Size = New-Object System.Drawing.Size(112, 32)
    $credentialForm.Controls.Add($testButton)

    $saveButton = New-Object System.Windows.Forms.Button
    $saveButton.Text = "Save"
    $saveButton.Location = New-Object System.Drawing.Point(138, 157)
    $saveButton.Size = New-Object System.Drawing.Size(78, 32)
    $credentialForm.Controls.Add($saveButton)

    $removeButton = New-Object System.Windows.Forms.Button
    $removeButton.Text = "Remove Saved"
    $removeButton.Location = New-Object System.Drawing.Point(224, 157)
    $removeButton.Size = New-Object System.Drawing.Size(112, 32)
    $credentialForm.Controls.Add($removeButton)

    $cancelButton = New-Object System.Windows.Forms.Button
    $cancelButton.Text = "Close"
    $cancelButton.Location = New-Object System.Drawing.Point(393, 157)
    $cancelButton.Size = New-Object System.Drawing.Size(80, 32)
    $cancelButton.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
    $credentialForm.CancelButton = $cancelButton
    $credentialForm.AcceptButton = $saveButton
    $credentialForm.Controls.Add($cancelButton)

    try {
        if (-not $script:sdModuleLoaded) {
            $modulePath = Join-Path $PSScriptRoot "..\addons\servicedesk\ShellOps.ServiceDesk.psm1"
            if (-not (Test-Path -LiteralPath $modulePath)) { throw "ServiceDesk module not found: $modulePath" }
            Import-Module -Name $modulePath -Force -ErrorAction Stop
            $script:sdModuleLoaded = $true
        }

        $savedExists = Test-ShellOpsServiceDeskCredentialExists
        $savedStatus.Text = if ($savedExists) { "A protected credential is saved for this Windows user." } else { "No saved credential found." }
        $removeButton.Enabled = $savedExists

        $testButton.Add_Click({
            $candidateKey = $keyBox.Text
            if ([string]::IsNullOrWhiteSpace($candidateKey)) {
                $dialogStatus.Text = "Enter the API key before testing."
                $dialogStatus.ForeColor = [System.Drawing.Color]::Firebrick
                return
            }
            $testButton.Enabled = $false
            $dialogStatus.Text = "Testing authentication and read access..."
            $dialogStatus.ForeColor = [System.Drawing.Color]::FromArgb(90, 106, 128)
            [System.Windows.Forms.Application]::DoEvents()
            try {
                [void](Test-ShellOpsServiceDeskConnection -ApiKey $candidateKey)
                $dialogStatus.Text = "Connection successful. The key has not been saved yet."
                $dialogStatus.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
            }
            catch {
                $dialogStatus.Text = "Connection test failed: $($_.Exception.Message)"
                $dialogStatus.ForeColor = [System.Drawing.Color]::Firebrick
            }
            finally {
                $testButton.Enabled = $true
                $candidateKey = $null
            }
        })

        $saveButton.Add_Click({
            $candidateKey = $keyBox.Text
            if ([string]::IsNullOrWhiteSpace($candidateKey)) {
                $dialogStatus.Text = "Enter the API key before saving."
                $dialogStatus.ForeColor = [System.Drawing.Color]::Firebrick
                return
            }
            $saveButton.Enabled = $false
            try {
                # Verify the candidate first. Invalid credentials never replace the existing saved key.
                [void](Test-ShellOpsServiceDeskConnection -ApiKey $candidateKey)
                $secureKey = ConvertTo-SecureString -String $candidateKey -AsPlainText -Force
                try {
                    Save-ShellOpsServiceDeskCredential -SecureKey $secureKey | Out-Null
                }
                finally {
                    if ($secureKey) { $secureKey.Dispose() }
                }
                $dialogStatus.Text = "Connection verified and credential saved securely for this Windows user."
                $dialogStatus.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
                $savedStatus.Text = "A protected credential is saved for this Windows user."
                $removeButton.Enabled = $true
                $keyBox.Clear()
                $credentialForm.DialogResult = [System.Windows.Forms.DialogResult]::OK
                $credentialForm.Close()
                $sdConnectionLabel.Text = "CREDENTIAL SAVED"
                $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
            }
            catch {
                $dialogStatus.Text = "Save failed: $($_.Exception.Message)"
                $dialogStatus.ForeColor = [System.Drawing.Color]::Firebrick
            }
            finally {
                $saveButton.Enabled = $true
                $candidateKey = $null
            }
        })

        $removeButton.Add_Click({
            if (-not (Test-ShellOpsServiceDeskCredentialExists)) {
                $dialogStatus.Text = "There is no saved credential to remove."
                $removeButton.Enabled = $false
                return
            }
            $answer = [System.Windows.Forms.MessageBox]::Show(
                "Remove the locally saved ServiceDesk credential for this Windows user? This does not revoke the API key on the ServiceDesk server.",
                "Remove Saved Credential",
                [System.Windows.Forms.MessageBoxButtons]::YesNo,
                [System.Windows.Forms.MessageBoxIcon]::Warning)
            if ($answer -ne [System.Windows.Forms.DialogResult]::Yes) { return }
            try {
                [void](Remove-ShellOpsServiceDeskCredential -Confirm:$false)
                $savedStatus.Text = "No saved credential found."
                $removeButton.Enabled = $false
                $dialogStatus.Text = "Local credential file removed. The API key itself remains valid until revoked server-side."
                $dialogStatus.ForeColor = [System.Drawing.Color]::FromArgb(38, 132, 86)
                $sdConnectionLabel.Text = "CREDENTIAL REMOVED"
                $sdConnectionLabel.ForeColor = [System.Drawing.Color]::FromArgb(105, 119, 139)
            }
            catch {
                $dialogStatus.Text = "Removal failed: $($_.Exception.Message)"
                $dialogStatus.ForeColor = [System.Drawing.Color]::Firebrick
            }
        })

        [void]$credentialForm.ShowDialog($form)
    }
    catch {
        $sdConnectionLabel.Text = "CREDENTIAL MANAGER ERROR"
        $sdConnectionLabel.ForeColor = [System.Drawing.Color]::Firebrick
        $sdDetails.Text = $_.Exception.Message
    }
    finally {
        $keyBox.Clear()
        $credentialForm.Dispose()
    }
})

$sdFilter.Add_TextChanged({
    if ($null -eq $script:sdRequests -or $script:sdRequests.Count -eq 0) { return }
    Update-SDGrid
})

$sdGrid.Add_SelectionChanged({
    if ($script:suppressSelectionChange) { return }
    if ($sdGrid.SelectedRows.Count -gt 0) {
        $selectedRequest = $sdGrid.SelectedRows[0].Tag
        # List endpoint objects are summaries; do not pretend they contain full detail fields.
        if ($selectedRequest) { Show-SDRequestDetails $selectedRequest -Summary }
    }
})

$sdGrid.Add_CellDoubleClick({
    if ($sdGrid.SelectedRows.Count -gt 0) {
        $selectedRequest = $sdGrid.SelectedRows[0].Tag
        if ($selectedRequest -and $selectedRequest.id) {
            $sdRequestId.Text = [string]$selectedRequest.id
            $sdLookupButton.PerformClick()
        }
    }
})

$horizonPanel = New-WorkspaceLandingPage `
    -Eyebrow "VMware Horizon Support" `
    -Summary "A dedicated workspace for VDI troubleshooting. No Horizon server queries or remote actions are performed in this build." `
    -Cards @(
        @{ Status = "PLANNED  |  LOCAL WORKFLOW"; Title = "Session lookup"; Detail = "A guided place to collect the desktop name, user, and connection details during a support call." },
        @{ Status = "PLANNED  |  FUTURE"; Title = "Desktop context"; Detail = "Show desktop type, pool, and relevant session information when an approved data source is available." },
        @{ Status = "PLANNED  |  FUTURE"; Title = "Troubleshooting notes"; Detail = "Keep common Horizon checks and safe support procedures close at hand." }
    ) `
    -FooterText "Horizon integration will be based on the access already available to the helpdesk account. No elevated permissions or server-side changes are assumed."
$content.Controls.Add($horizonPanel)

# Navigation
$buttonNames = @(
    "Dashboard",
    "IT Utilities",
    "ServiceDesk",
    "Horizon Tools",
    "Admin Consoles"
)

$script:navButtons = @{}
$y = 28

$brandLabel = New-Object System.Windows.Forms.Label
$brandLabel.Text = "SHELLOPS  /  IT OPERATIONS"
$brandLabel.Location = New-Object System.Drawing.Point(20, 18)
$brandLabel.Size = New-Object System.Drawing.Size(170, 24)
$brandLabel.ForeColor = [System.Drawing.Color]::FromArgb(145, 164, 188)
$brandLabel.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)
$nav.Controls.Add($brandLabel)

$navSection = New-Object System.Windows.Forms.Label
$navSection.Text = "WORKSPACE"
$navSection.Location = New-Object System.Drawing.Point(20, 62)
$navSection.Size = New-Object System.Drawing.Size(160, 20)
$navSection.ForeColor = [System.Drawing.Color]::FromArgb(120, 140, 164)
$navSection.Font = New-Object System.Drawing.Font("Segoe UI", 8, [System.Drawing.FontStyle]::Bold)
$nav.Controls.Add($navSection)

$y = 92
foreach ($name in $buttonNames) {
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $name
    $button.Location = New-Object System.Drawing.Point(12, $y)
    $button.Size = New-Object System.Drawing.Size(181, 44)
    $button.FlatStyle = "Flat"
    $button.FlatAppearance.BorderSize = 0
    $button.FlatAppearance.MouseOverBackColor = [System.Drawing.Color]::FromArgb(39, 55, 78)
    $button.TextAlign = "MiddleLeft"
    $button.Padding = New-Object System.Windows.Forms.Padding(14, 0, 0, 0)
    $button.BackColor = [System.Drawing.Color]::FromArgb(23, 34, 53)
    $button.ForeColor = [System.Drawing.Color]::FromArgb(211, 220, 232)
    $button.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
    $button.Cursor = [System.Windows.Forms.Cursors]::Hand
    $script:navButtons[$name] = $button

    $button.Add_Click({
        $selected = $this.Text
        $heading.Text = $selected
        $dashboardPanel.Visible = ($selected -eq "Dashboard")
        $utilityPanel.Visible = ($selected -eq "IT Utilities")
        $serviceDeskPanel.Visible = ($selected -eq "ServiceDesk")
        $horizonPanel.Visible = ($selected -eq "Horizon Tools")
        $adminPanel.Visible = ($selected -eq "Admin Consoles")

        switch ($selected) {
            "Dashboard" {
                $description.Text = "Your workstation at a glance, with quick access to everyday support tools."
            }
            "IT Utilities" {
                $description.Text = "Local Windows troubleshooting tools."
            }
            "ServiceDesk" {
                $description.Text = "Live, read-only ServiceDesk requests and ticket details."
            }
            "Horizon Tools" {
                $description.Text = "Virtual desktop support workspace. No live Horizon queries are made yet."
            }
            "Admin Consoles" {
                $description.Text = "Windows management consoles. Remote changes are not performed automatically."
            }
        }

        foreach ($navName in $script:navButtons.Keys) {
            $navButton = $script:navButtons[$navName]
            if ($navName -eq $selected) {
                $navButton.BackColor = [System.Drawing.Color]::FromArgb(48, 105, 177)
                $navButton.ForeColor = [System.Drawing.Color]::White
                $navButton.Font = New-Object System.Drawing.Font("Segoe UI Semibold", 9.5, [System.Drawing.FontStyle]::Bold)
            } else {
                $navButton.BackColor = [System.Drawing.Color]::FromArgb(23, 34, 53)
                $navButton.ForeColor = [System.Drawing.Color]::FromArgb(211, 220, 232)
                $navButton.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)
            }
        }
        $status.Text = "Workspace: $selected"
    })

    $nav.Controls.Add($button)
    $y += 52
}

# Dashboard shortcuts use the same navigation handlers as the sidebar.
$dashUtilityButton.Add_Click({ $script:navButtons["IT Utilities"].PerformClick() })
$dashAdminButton.Add_Click({ $script:navButtons["Admin Consoles"].PerformClick() })

# Consistent button styling for the utility and console workspaces.
$accent = [System.Drawing.Color]::FromArgb(48, 105, 177)
$neutralButton = [System.Drawing.Color]::FromArgb(232, 238, 246)
foreach ($control in @($pingButton, $dnsButton, $mrcButton, $copyButton, $clearButton, $systemButton, $networkButton, $dashUtilityButton, $dashAdminButton)) {
    $control.FlatStyle = "Flat"
    $control.FlatAppearance.BorderColor = [System.Drawing.Color]::FromArgb(213, 222, 233)
    $control.FlatAppearance.BorderSize = 1
    $control.BackColor = $neutralButton
    $control.ForeColor = [System.Drawing.Color]::FromArgb(35, 52, 75)
    $control.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $control.Cursor = [System.Windows.Forms.Cursors]::Hand
}
$pingButton.BackColor = $accent
$pingButton.ForeColor = [System.Drawing.Color]::White

# Keep the selector, active-console strip, embedded console, and status bar aligned.
$adminPanel.Add_Resize({
    $innerWidth = [Math]::Max(420, $adminPanel.ClientSize.Width)
    $innerHeight = [Math]::Max(300, $adminPanel.ClientSize.Height)
    $adminIntro.Width = $innerWidth
    $adminHint.Width = $innerWidth
    $consoleBar.Width = $innerWidth
    $consoleHeader.Width = $innerWidth
    $activeConsoleDetail.Width = [Math]::Max(200, $innerWidth - 34)
    $mmcHost.Width = $innerWidth
    $mmcHost.Height = [Math]::Max(100, $innerHeight - 210)
    $adminStatusPanel.Location = New-Object System.Drawing.Point(0, ($innerHeight - 30))
    $adminStatusPanel.Width = $innerWidth
    $adminStatus.Width = [Math]::Max(200, $innerWidth - 20)
    Set-HostedMmcBounds
})

# Keep the ServiceDesk workspace aligned as the main window changes size.
# Note: $serviceDeskPanel now has a single Add_Resize handler; the generic
# workspace-page handler below intentionally applies only to $horizonPanel.
$serviceDeskPanel.Add_Resize({
    $w = [Math]::Max(500, $serviceDeskPanel.ClientSize.Width)
    $h = [Math]::Max(350, $serviceDeskPanel.ClientSize.Height)
    $sdTop.Width = $w
    $sdGrid.Width = $w
    $sdGrid.Height = [Math]::Max(130, [int](($h - 84) * 0.42))
    $sdDetailsTitle.Location = New-Object System.Drawing.Point(0, ($sdGrid.Bottom + 12))
    $sdDetails.Location = New-Object System.Drawing.Point(0, ($sdGrid.Bottom + 40))
    $sdDetails.Size = New-Object System.Drawing.Size($w, [Math]::Max(70, $h - $sdGrid.Bottom - 100))
    $sdFooter.Location = New-Object System.Drawing.Point(0, ($h - 24))
    $sdFooter.Width = $w
})

# Keep the landing-page card area aligned when the main window is resized.
# Only $horizonPanel uses this generic handler now (ShellOps 0.2.0-preview - avoids double-handler
# on $serviceDeskPanel, which has its own workspace-specific handler above).
foreach ($workspacePage in @($horizonPanel)) {
    $workspacePage.Add_Resize({
        foreach ($child in $this.Controls) {
            if ($child -is [System.Windows.Forms.FlowLayoutPanel]) {
                $child.Width = [Math]::Max(420, ($this.ClientSize.Width - 20))
            }
            elseif ($child -is [System.Windows.Forms.Panel] -and $child.Height -eq 58) {
                $child.Width = [Math]::Max(420, ($this.ClientSize.Width - 20))
                $child.Location = New-Object System.Drawing.Point(0, ($this.ClientSize.Height - 58))
            }
        }
    })
}

# Select Dashboard on startup and establish the active navigation state.
$dashboardPanel.Visible = $true
$utilityPanel.Visible = $false
$serviceDeskPanel.Visible = $false
$horizonPanel.Visible = $false
$adminPanel.Visible = $false
$script:navButtons["Dashboard"].PerformClick()

# Close the MMC process launched by ShellOps when the application exits.
$form.Add_FormClosing({ Stop-HostedMmc })

$dashboardPanel.Add_Resize({
    $w = $dashboardPanel.ClientSize.Width
    if ($w -gt 500) {
        $gap = 14
        $cardW = [Math]::Max(180, [int](($w - (2 * $gap)) / 3))
        foreach ($card in $dashboardPanel.Controls | Where-Object { $_ -is [System.Windows.Forms.Panel] }) {
            if ($card.Location.Y -eq 0) {
                $idx = [int]$card.Tag
                $card.Width = $cardW
                $card.Location = New-Object System.Drawing.Point(($idx * ($cardW + $gap)), 0)
            }
        }
        $dashOsValue.Parent.Width = [Math]::Max(220, [int]($w * 0.52))
        $dashPowerShellValue.Parent.Location = New-Object System.Drawing.Point(([int]($w * 0.54)), 128)
        $dashPowerShellValue.Parent.Width = [Math]::Max(180, [int]($w * 0.28))
    }
})

# Start the application
[void]$form.ShowDialog()
