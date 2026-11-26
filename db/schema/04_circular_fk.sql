-- Add this after both tables exist because branch and event reference each other.
ALTER TABLE branch
    ADD CONSTRAINT branch_fork_event_fk FOREIGN KEY (parent_id, fork_event) REFERENCES event(branch_id, event_id);
