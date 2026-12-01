' ORBIT silent launcher
' Starts the local ORBIT server with no console window, no browser popup and no error dialogs.
' Used by the Windows autostart shortcut; install it with 设置开机自启.cmd.
'
' Design notes:
' - WMI is checked first, so a second launch is a no-op instead of a doomed EADDRINUSE child.
' - Output is never redirected into a log file: a redirected handle is inherited by the long-lived
'   server process and would lock that file for the whole session.
' - Logging is best-effort. A locked or unwritable log must degrade to silence, never to a modal
'   "Windows Script Host" dialog at login.

Option Explicit

Dim shell, fso, projectDir, scriptPath, logDir, logFile, already, command
Dim wmi, procs, proc, cmdLine, http, waited, up

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
projectDir = fso.GetParentFolderName(WScript.ScriptFullName)
scriptPath = fso.BuildPath(projectDir, "Start-Orbit.ps1")
logDir = fso.BuildPath(projectDir, ".cache")
logFile = fso.BuildPath(logDir, "orbit-autostart.log")

Sub LogLine(text)
    Dim f, h
    On Error Resume Next
    Set f = CreateObject("Scripting.FileSystemObject")
    If Not f.FolderExists(logDir) Then f.CreateFolder logDir
    If f.FileExists(logFile) Then
        If f.GetFile(logFile).Size > 262144 Then f.DeleteFile logFile, True
    End If
    Set h = f.OpenTextFile(logFile, 8, True)
    h.WriteLine Now & "  " & text
    h.Close
    Set h = Nothing
    Set f = Nothing
    Err.Clear
    On Error GoTo 0
End Sub

If Not fso.FileExists(scriptPath) Then
    LogLine "missing Start-Orbit.ps1 next to this script"
    WScript.Quit 1
End If

' Only one ORBIT server may exist; do not spawn a second one that would fail on the port.
already = False
On Error Resume Next
Set wmi = GetObject("winmgmts:\\.\root\cimv2")
Set procs = wmi.ExecQuery("SELECT CommandLine FROM Win32_Process WHERE Name = 'node.exe'")
For Each proc In procs
    cmdLine = ""
    cmdLine = proc.CommandLine
    If Not IsNull(cmdLine) And Len(cmdLine) > 0 Then
        If InStr(LCase(cmdLine), "server/index.mjs") > 0 Then
            already = True
            Exit For
        End If
    End If
Next
On Error GoTo 0

LogLine "running=" & CStr(already)

If already Then
    Set fso = Nothing
    Set shell = Nothing
    WScript.Quit 0
End If

' window style 0 = hidden, bWaitOnReturn = False so login is never blocked
command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File """ & scriptPath & """ -NoBrowser"
shell.Run command, 0, False

' Record the outcome, so a failed start leaves a trace instead of silence.
up = False
waited = 0
Do While waited < 30
    WScript.Sleep 1000
    waited = waited + 1
    On Error Resume Next
    Set http = CreateObject("MSXML2.XMLHTTP")
    http.Open "GET", "http://127.0.0.1:4173/api/health", False
    http.Send
    If Err.Number = 0 Then
        If http.Status = 200 And InStr(http.ResponseText, "orbit-osu-reader") > 0 Then up = True
    End If
    Err.Clear
    On Error GoTo 0
    If up Then Exit Do
Loop

If up Then
    LogLine "up after " & CStr(waited) & "s"
Else
    LogLine "NOT up after 30s - see .cache\orbit.stderr.log"
End If

Set fso = Nothing
Set shell = Nothing
