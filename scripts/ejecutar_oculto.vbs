Dim comando, i, argumento
comando = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File"
For i = 0 To WScript.Arguments.Count - 1
    argumento = WScript.Arguments(i)
    If Left(argumento, 1) = "-" Then
        comando = comando & " " & argumento
    Else
        comando = comando & " """ & argumento & """"
    End If
Next
WScript.Quit CreateObject("WScript.Shell").Run(comando, 0, True)
