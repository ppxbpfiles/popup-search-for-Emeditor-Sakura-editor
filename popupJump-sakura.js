// License: MIT
// popupJump macro for Sakura Editor
// WSH macro backed by the shared PowerShell picker.

var SHELL_PROG_ID = ["W", "Script.Shell"].join("");

main();

function main() {
  var filePath = Editor.GetFilename();
  var scriptPath;
  if (!filePath || filePath.indexOf("無題") >= 0) {
    showMessage("Save the file before running psearch.");
    return;
  }
  scriptPath = resolveSiblingPath("Select-PsearchMatch.ps1");
  if (!scriptPath) {
    showMessage("Select-PsearchMatch.ps1 was not found.");
    return;
  }

  var termInfo = getSearchTerm();
  if (!termInfo || !termInfo.term) {
    showMessage("No search term.");
    return;
  }

  var outFile = getTempFilePath("out");
  var errFile = getTempFilePath("err");
  var shell = new ActiveXObject(SHELL_PROG_ID);
  var exec;
  var cmd = buildCommand(scriptPath, filePath, termInfo.term, termInfo.fromSelection, outFile, errFile);

  exec = shell.Exec(cmd);
  waitForPicker(exec, outFile, errFile);

  var errText = readTextFile(errFile);
  deleteFile(errFile);
  if (errText) {
    showMessage("psearch failed:\r\n\r\n" + errText);
    deleteFile(outFile);
    return;
  }

  var lineNo = readSelectedLine(outFile);
  if (lineNo > 0) {
    jumpToResult(lineNo, termInfo.term);
  }
}

function getSearchTerm() {
  var selected = trim(Editor.GetSelectedString(0));
  if (selected) {
    return { term: stripQuotes(selected), fromSelection: true };
  }
  var current = stripQuotes(trim(Editor.ExpandParameter("$C")));
  return current ? { term: current, fromSelection: false } : null;
}

function buildCommand(scriptPath, filePath, term, fromSelection, outFile, errFile) {
  var parts = [];
  parts.push('cmd /c powershell -ExecutionPolicy Bypass -File ');
  parts.push(q(scriptPath));
  parts.push(' -FilePath ');
  parts.push(q(filePath));
  parts.push(' -Term ');
  parts.push(q(term));
  if (fromSelection) {
    parts.push(' -FromSelection');
  }
  parts.push(' 1> ');
  parts.push(q(outFile));
  parts.push(' 2> ');
  parts.push(q(errFile));
  return parts.join('');
}

function readSelectedLine(path) {
  var text = readTextFile(path);
  deleteFile(path);
  if (!text) {
    return -1;
  }
  var n = parseInt(text, 10);
  return isNaN(n) ? -1 : n;
}

function readTextFile(path) {
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var ts;
  var parts = [];
  if (!fso.FileExists(path)) {
    return "";
  }
  ts = fso.OpenTextFile(path, 1, false);
  while (!ts.AtEndOfStream) {
    parts.push(ts.ReadLine());
  }
  ts.Close();
  return trim(parts.join("\r\n"));
}

function waitForPicker(exec, outFile, errFile) {
  var shell = new ActiveXObject(SHELL_PROG_ID);
  var start = new Date().getTime();
  var timeoutMs = 10 * 60 * 1000;

  while (true) {
    if (fileHasContent(outFile) || fileHasContent(errFile)) {
      return;
    }
    if (exec.Status !== 0) {
      return;
    }
    if ((new Date().getTime() - start) > timeoutMs) {
      try {
        exec.Terminate();
      } catch (e) {
      }
      return;
    }
    shell.Popup("", 1, "popupJump", 0);
  }
}

function fileHasContent(path) {
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  try {
    return fso.FileExists(path) && fso.GetFile(path).Size > 0;
  } catch (e) {
  }
  return false;
}

function deleteFile(path) {
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  try {
    if (fso.FileExists(path)) {
      fso.DeleteFile(path, true);
    }
  } catch (e) {
  }
}

function getTempFilePath(kind) {
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var temp = new ActiveXObject(SHELL_PROG_ID).ExpandEnvironmentStrings("%TEMP%");
  return fso.BuildPath(temp, "psearch-sakura-" + kind + "-" + new Date().getTime() + ".txt");
}

function resolveSiblingPath(name) {
  var fso = new ActiveXObject("Scripting.FileSystemObject");
  var scriptFile = Editor.ExpandParameter("$M");
  if (!scriptFile) {
    return "";
  }
  return fso.BuildPath(fso.GetParentFolderName(scriptFile), name);
}

function jumpToResult(lineNo, term) {
  var lineText = Editor.GetLineStr(lineNo);
  var startCol = findMatchColumn(lineText, term);
  if (startCol < 1) {
    Editor.MoveCursor(lineNo, 1, 0);
    return;
  }
  Editor.MoveCursor(lineNo, startCol, 0);
  Editor.MoveCursor(lineNo, startCol + term.length, 1);
}

function findMatchColumn(lineText, term) {
  var index;
  if (!lineText || !term) {
    return -1;
  }
  index = lineText.toLowerCase().indexOf(term.toLowerCase());
  return index >= 0 ? index + 1 : -1;
}

function q(s) {
  return '"' + String(s).replace(/"/g, '""') + '"';
}

function trim(s) {
  return String(s).replace(/^\s+|\s+$/g, "");
}

function stripQuotes(s) {
  return trim(String(s).replace(/^"(.*)"$/, "$1"));
}

function showMessage(text) {
  try {
    new ActiveXObject(SHELL_PROG_ID).Popup(String(text), 0, "popupJump", 0);
  } catch (e) {
  }
}
