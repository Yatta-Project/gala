/*
 * Copyright 2025 elementary, Inc. (https://elementary.io)
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Authored by: Leonhard Kargl <leo.kargl@proton.me>
 */

public class Gala.WorkspaceRow : Widget {
    public const int WORKSPACE_GAP = 24;

    public WindowManager wm { get; construct; }

    public WorkspaceRow (WindowManager wm) {
        Object (wm: wm);
    }

    construct {
        unowned var manager = wm.get_display ().get_workspace_manager ();
        manager.workspace_added.connect (add_workspace);
        manager.workspace_removed.connect (remove_workspace);
        manager.workspaces_reordered.connect (update_order);

        for (int i = 0; i < manager.n_workspaces; i++) {
            add_workspace (i);
        }
    }

    public override void allocate (Clutter.ActorBox allocation) {
        set_allocation (allocation);

        double progress = get_current_progress (SWITCH_WORKSPACE);
        int index = 0;
        for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
            float preferred_width;
            child.get_preferred_width (-1, null, out preferred_width);

            var child_x = (float) Math.round ((progress + index) * (preferred_width + WORKSPACE_GAP));

            child.allocate_preferred_size (child_x, 0);

            index++;
        }
    }

    public override void update_progress (GestureAction action, double to) {
        if (action == SWITCH_WORKSPACE) {
            queue_relayout ();
        }
    }

    private void add_workspace (int index) {
        var workspace = wm.get_display ().get_workspace_manager ().get_workspace_by_index (index);
        insert_child_at_index (new WorkspaceClone (wm, workspace), index);
        update_order ();
    }

    private void remove_workspace (int index) {
        unowned var manager = wm.get_display ().get_workspace_manager ();
        Clutter.Actor? target_child = null;
        for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
            var ws_clone = (WorkspaceClone) child;
            bool still_exists = false;
            for (int i = 0; i < manager.n_workspaces; i++) {
                if (manager.get_workspace_by_index (i) == ws_clone.workspace) {
                    still_exists = true;
                    break;
                }
            }
            if (!still_exists) {
                target_child = child;
                break;
            }
        }
        if (target_child != null) {
            remove_child (target_child);
        } else {
            var child_at_idx = get_child_at_index (index);
            if (child_at_idx != null) {
                remove_child (child_at_idx);
            }
        }
        update_order ();
    }

    private void update_order () {
        var clones = new GLib.List<WorkspaceClone> ();
        for (var child = get_first_child (); child != null; child = child.get_next_sibling ()) {
            clones.append ((WorkspaceClone) child);
        }
        clones.sort ((a, b) => {
            return a.workspace.index () - b.workspace.index ();
        });
        int idx = 0;
        foreach (var clone in clones) {
            set_child_at_index (clone, idx++);
        }
    }

    public override bool move_focus (FocusDirection direction) {
        var widget = (Widget) get_child_at_index ((int) (-get_current_commit (SWITCH_WORKSPACE)));
        return widget.focus (direction);
    }
}
