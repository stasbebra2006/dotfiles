function initUi()
  app.registerUi({ menu = "Tablet: Pen", callback = "selectPen", accelerator = "<Control><Shift>F1" })
  app.registerUi({ menu = "Tablet: Highlighter", callback = "selectHighlighter", accelerator = "<Control><Shift>F2" })
  app.registerUi({ menu = "Tablet: Eraser", callback = "selectEraser", accelerator = "<Control><Shift>F3" })
  app.registerUi({ menu = "Tablet: Select Region", callback = "selectRegion", accelerator = "<Control><Shift>F4" })
end

function selectPen()
  app.changeActionState("select-tool", app.C.Tool_pen)
end

function selectHighlighter()
  app.changeActionState("select-tool", app.C.Tool_highlighter)
end

function selectEraser()
  app.changeActionState("select-tool", app.C.Tool_eraser)
end

function selectRegion()
  app.changeActionState("select-tool", app.C.Tool_selectRegion)
end
