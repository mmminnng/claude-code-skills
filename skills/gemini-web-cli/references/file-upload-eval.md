# File Upload via eval (verified workaround for `opencli upload` bug)

When `opencli browser gemini upload <file>` fails with `SyntaxError: Identifier 'markerAttr' has already been declared` (opencli v1.7.22 bug), use `eval` to inject file content into the hidden `<input type=file>` element.

## Verified eval code (text files)

```powershell
opencli browser gemini eval "(()=>{
  const i=document.querySelector('input[type=file]');
  if(!i) return 'ERROR: no file input found';
  const c='<file content as string>';
  const f=new File([c], 'filename.txt', {type:'text/plain'});
  const dt=new DataTransfer();
  dt.items.add(f);
  Object.defineProperty(i,'files',{value:dt.files});
  i.dispatchEvent(new Event('change',{bubbles:true}));
  return 'OK:'+f.name;
})()"
```

## Notes

- **In-memory only**: Creates File objects in browser memory, not read from disk. Suitable for text files created or read by the agent.
- **Binary files**: For images/PDFs, use CDP `DOM.setFileInputFiles` instead (runs in a separate Python script on Windows).
- **Verification**: After `eval`, run `opencli browser gemini state` — look for a `gem-attachment` chip showing the filename.
- **Index shift**: After file attachment, button indexes shift by ~3-4. Re-state before clicking send.

## Full two-run verification

**Run 1 (first load)**: upload-btn=199, upload-file=206, input=201, send=210
**Run 2 (fresh page)**: upload-btn=139, upload-file=146, input=136/141, send=154

Always re-discover via `state` before clicking.
