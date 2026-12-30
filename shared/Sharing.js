.pragma library

// Saving a folder's sharing writes the whole list. Take over what changed
// elsewhere since the form was opened, keep what was changed in the form.
function merged(selected, original, current) {
    return selected.filter(id => original.indexOf(id) < 0 || current.indexOf(id) >= 0)
        .concat(current.filter(id => original.indexOf(id) < 0 && selected.indexOf(id) < 0));
}
