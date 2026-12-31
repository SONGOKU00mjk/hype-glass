/* {{theme_id}} — generated; Foto rasi theme for the Hypr Glass rice. */
@define-color bg {{foto_bg}};
@define-color fg #{{text}};
@define-color sel #{{accent}};
@define-color sel_fg #{{accent_fg}};
@define-color accent #{{accent2}};
@define-color border {{foto_border}};

* {
    background-color: transparent;
    text-color: @fg;
}

window {
    background-color: @bg;
    text-color: @fg;
    border: 2px solid @border;
    border-color: @border;
    border-radius: 16px;
    padding: 12px;
}

prompt {
    text-color: @accent;
}

entry {
    text-color: @fg;
}

element {
    padding: 6px;
}

element selected {
    background-color: @sel;
    text-color: @sel_fg;
}

element-text {
    text-color: @fg;
}

element-text selected {
    text-color: @sel_fg;
}
