--
-- PostgreSQL database dump
--

\restrict 2yJkYke3XDBoeuF2r5TnTdXnrNl1VcnbVg8s5ZmVV1uzCbLOyE0tmhXpB9cvdCX

-- Dumped from database version 17.11
-- Dumped by pg_dump version 17.11

-- Started on 2026-11-29 14:10:57

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 6 (class 2615 OID 32777)
-- Name: core; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA core;


ALTER SCHEMA core OWNER TO postgres;

--
-- TOC entry 8 (class 2615 OID 33753)
-- Name: finance; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA finance;


ALTER SCHEMA finance OWNER TO postgres;

--
-- TOC entry 11 (class 2615 OID 32841)
-- Name: hr; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA hr;


ALTER SCHEMA hr OWNER TO postgres;

--
-- TOC entry 9 (class 2615 OID 35772)
-- Name: inventory; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA inventory;


ALTER SCHEMA inventory OWNER TO postgres;

--
-- TOC entry 10 (class 2615 OID 36965)
-- Name: production; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA production;


ALTER SCHEMA production OWNER TO postgres;

--
-- TOC entry 7 (class 2615 OID 32944)
-- Name: sales; Type: SCHEMA; Schema: -; Owner: postgres
--

CREATE SCHEMA sales;


ALTER SCHEMA sales OWNER TO postgres;

--
-- TOC entry 674 (class 1255 OID 37781)
-- Name: apply_approved_bank_transaction_correction(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.apply_approved_bank_transaction_correction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_match_id INTEGER;
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        SELECT reconciliation_match_id
        INTO v_match_id
        FROM finance.bank_reconciliation_matches
        WHERE bank_transaction_id = NEW.bank_transaction_id
          AND matching_status = 'Matched'
        FOR UPDATE;

        IF v_match_id IS NOT NULL THEN

            UPDATE finance.bank_reconciliation_matches
            SET
                matching_status = 'Reversed',
                matching_notes = CONCAT_WS(
                    ' | ',
                    matching_notes,
                    'Released under approved correction '
                    || NEW.correction_reference
                    || ': '
                    || NEW.correction_reason
                )
            WHERE reconciliation_match_id = v_match_id;

        END IF;

        UPDATE finance.bank_statement_transactions
        SET
            transaction_reference = COALESCE(
                NEW.proposed_transaction_reference,
                transaction_reference
            ),
            transaction_date = COALESCE(
                NEW.proposed_transaction_date,
                transaction_date
            ),
            transaction_amount = COALESCE(
                NEW.proposed_transaction_amount,
                transaction_amount
            ),
            transaction_description = COALESCE(
                NEW.proposed_transaction_description,
                transaction_description
            ),
            reconciliation_status = 'Unmatched'
        WHERE bank_transaction_id = NEW.bank_transaction_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'The bank transaction for this correction could not be found.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.apply_approved_bank_transaction_correction() OWNER TO postgres;

--
-- TOC entry 680 (class 1255 OID 38039)
-- Name: apply_financial_period_approval_status(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.apply_financial_period_approval_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status = 'Approved'
       AND OLD.approval_status = 'Pending'
       AND NEW.approval_stage = 'Financial Review'
    THEN
        UPDATE finance.financial_period_closures
        SET closure_status = 'Approved'
        WHERE period_closure_id = NEW.period_closure_id
          AND closure_status = 'Under Review';

    ELSIF NEW.approval_status = 'Rejected'
       AND OLD.approval_status = 'Pending'
       AND NEW.approval_stage = 'Financial Review'
    THEN
        UPDATE finance.financial_period_closures
        SET closure_notes = COALESCE(closure_notes, '')
            || E'\nFinancial review rejected: '
            || NEW.approval_notes
        WHERE period_closure_id = NEW.period_closure_id;

    ELSIF NEW.approval_status = 'Approved'
       AND OLD.approval_status = 'Pending'
       AND NEW.approval_stage = 'Final Closure'
    THEN
        UPDATE finance.financial_period_closures
        SET closure_status = 'Closed'
        WHERE period_closure_id = NEW.period_closure_id
          AND closure_status = 'Approved';

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.apply_financial_period_approval_status() OWNER TO postgres;

--
-- TOC entry 683 (class 1255 OID 37865)
-- Name: archive_bank_reconciliation_match(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.archive_bank_reconciliation_match() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_action_by INTEGER;
BEGIN
    IF OLD.matching_status IS DISTINCT FROM NEW.matching_status THEN

        v_action_by := NEW.matched_by;

        IF NEW.matching_status = 'Reversed' THEN
            SELECT approved_by
            INTO v_action_by
            FROM finance.bank_transaction_corrections
            WHERE bank_transaction_id = NEW.bank_transaction_id
              AND approval_status = 'Approved'
            ORDER BY approved_at DESC
            LIMIT 1;
        END IF;

        INSERT INTO finance.bank_reconciliation_match_history (
            original_match_id,
            bank_transaction_id,
            supplier_payment_id,
            matched_amount,
            matching_status,
            originally_matched_by,
            originally_matched_at,
            matching_notes,
            history_action,
            action_reason,
            action_by
        )
        VALUES (
            OLD.reconciliation_match_id,
            OLD.bank_transaction_id,
            OLD.supplier_payment_id,
            OLD.matched_amount,
            OLD.matching_status,
            OLD.matched_by,
            OLD.matched_at,
            OLD.matching_notes,
            CASE
                WHEN NEW.matching_status = 'Reversed'
                    THEN 'Released for Correction'
                ELSE 'Superseded by Rematching'
            END,
            COALESCE(
                NEW.matching_notes,
                'Formal reconciliation match status changed.'
            ),
            COALESCE(v_action_by, NEW.matched_by)
        );

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.archive_bank_reconciliation_match() OWNER TO postgres;

--
-- TOC entry 670 (class 1255 OID 37813)
-- Name: complete_bank_statement_reclosure(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.complete_bank_statement_reclosure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE finance.bank_statement_closures
    SET closure_status = 'Closed'
    WHERE closure_id = NEW.closure_id
      AND closure_status = 'Reopened';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Unable to complete reclosure: statement is not reopened.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.complete_bank_statement_reclosure() OWNER TO postgres;

--
-- TOC entry 679 (class 1255 OID 38038)
-- Name: decide_financial_period_approval(integer, integer, character varying, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.decide_financial_period_approval(p_period_approval_id integer, p_approved_by integer, p_decision character varying, p_decision_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_closure_id INTEGER;
    v_approval_stage VARCHAR(30);
    v_approval_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_employee_status VARCHAR(20);
BEGIN
    SELECT
        pa.period_closure_id,
        pa.approval_stage,
        pa.approval_status,
        fpc.prepared_by
    INTO
        v_period_closure_id,
        v_approval_stage,
        v_approval_status,
        v_prepared_by
    FROM finance.financial_period_approvals pa
    JOIN finance.financial_period_closures fpc
        ON fpc.period_closure_id = pa.period_closure_id
    WHERE pa.period_approval_id = p_period_approval_id
    FOR UPDATE OF pa, fpc;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Financial period approval record not found.';
    END IF;

    IF v_approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Only pending approval requests can receive a decision.';
    END IF;

    IF p_decision NOT IN ('Approved', 'Rejected') THEN
        RAISE EXCEPTION
            'Decision must be Approved or Rejected.';
    END IF;

    IF p_decision_notes IS NULL
       OR BTRIM(p_decision_notes) = ''
    THEN
        RAISE EXCEPTION
            'Decision notes are required.';
    END IF;

    IF p_approved_by = v_prepared_by THEN
        RAISE EXCEPTION
            'Period preparer cannot approve their own financial period.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = p_approved_by;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Approver must be an active employee.';
    END IF;

    UPDATE finance.financial_period_approvals
    SET
        approval_status = p_decision,
        approved_by = p_approved_by,
        decided_at = CURRENT_TIMESTAMP,
        approval_notes = approval_notes
            || E'\nDecision notes: '
            || BTRIM(p_decision_notes)
    WHERE period_approval_id = p_period_approval_id;

END;
$$;


ALTER FUNCTION finance.decide_financial_period_approval(p_period_approval_id integer, p_approved_by integer, p_decision character varying, p_decision_notes text) OWNER TO postgres;

--
-- TOC entry 678 (class 1255 OID 37977)
-- Name: generate_financial_period_checklist(integer); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.generate_financial_period_checklist(p_period_closure_id integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inserted_count INTEGER;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM finance.financial_period_closures
        WHERE period_closure_id = p_period_closure_id
          AND closure_status = 'Draft'
    ) THEN
        RAISE EXCEPTION
            'A valid financial period in Draft status is required.';
    END IF;

    INSERT INTO finance.financial_period_reconciliation_checklist (
        period_closure_id,
        control_reference,
        control_name,
        control_description,
        is_mandatory
    )
    SELECT
        p_period_closure_id,
        control_reference,
        control_name,
        control_description,
        is_mandatory
    FROM finance.financial_period_control_templates
    WHERE is_active = TRUE
    ORDER BY display_order;

    GET DIAGNOSTICS v_inserted_count = ROW_COUNT;

    RETURN v_inserted_count;
END;
$$;


ALTER FUNCTION finance.generate_financial_period_checklist(p_period_closure_id integer) OWNER TO postgres;

--
-- TOC entry 684 (class 1255 OID 37867)
-- Name: guard_bank_reconciliation_match_status(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.guard_bank_reconciliation_match_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.matching_status IS DISTINCT FROM NEW.matching_status THEN

        IF OLD.matching_status = 'Matched'
           AND NEW.matching_status = 'Reversed' THEN

            IF NOT EXISTS (
                SELECT 1
                FROM finance.bank_transaction_corrections bc
                WHERE bc.bank_transaction_id = NEW.bank_transaction_id
                  AND bc.approval_status = 'Approved'
                  AND bc.approved_at IS NOT NULL
            ) THEN
                RAISE EXCEPTION
                    'A formal match can only be released through an approved bank transaction correction.';
            END IF;

        ELSIF OLD.matching_status = 'Reversed'
              AND NEW.matching_status = 'Matched' THEN

            IF NOT EXISTS (
                SELECT 1
                FROM finance.bank_transaction_corrections bc
                JOIN finance.bank_statement_transactions bst
                  ON bst.bank_transaction_id = bc.bank_transaction_id
                WHERE bc.bank_transaction_id = NEW.bank_transaction_id
                  AND bc.approval_status = 'Approved'
                  AND bst.reconciliation_status = 'Unmatched'
            ) THEN
                RAISE EXCEPTION
                    'A reversed match can only be restored through an approved correction and controlled reconciliation.';
            END IF;

        ELSE
            RAISE EXCEPTION
                'This reconciliation match status transition is not authorized.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.guard_bank_reconciliation_match_status() OWNER TO postgres;

--
-- TOC entry 706 (class 1255 OID 38214)
-- Name: log_customer_payment_status_change(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.log_customer_payment_status_change() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_changed_by INTEGER;
BEGIN
    IF NEW.payment_status IS DISTINCT FROM OLD.payment_status THEN

        v_changed_by :=
            NULLIF(
                current_setting('freesia.employee_id', TRUE),
                ''
            )::INTEGER;

        IF v_changed_by IS NULL THEN
            RAISE EXCEPTION
                'Employee context is required for payment status changes.';
        END IF;

        IF NULLIF(BTRIM(NEW.payment_notes), '') IS NULL THEN
            RAISE EXCEPTION
                'A reason must be recorded before changing payment status.';
        END IF;

        INSERT INTO finance.customer_payment_status_history (
            payment_id,
            previous_status,
            new_status,
            changed_by,
            change_reason
        )
        VALUES (
            NEW.payment_id,
            OLD.payment_status,
            NEW.payment_status,
            v_changed_by,
            NEW.payment_notes
        );

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.log_customer_payment_status_change() OWNER TO postgres;

--
-- TOC entry 701 (class 1255 OID 38151)
-- Name: log_follow_up_status_change(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.log_follow_up_status_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_employee_id INTEGER;
    v_change_notes TEXT;
    v_action_type VARCHAR(30);
BEGIN
    IF OLD.follow_up_status IS DISTINCT FROM NEW.follow_up_status THEN

        v_employee_id :=
            NULLIF(current_setting('freesia.employee_id', TRUE), '')::INTEGER;

        IF v_employee_id IS NULL THEN
            v_employee_id := NEW.raised_by;
        END IF;

        IF OLD.follow_up_status IN ('Resolved', 'Closed')
           AND NEW.follow_up_status IN ('Open', 'In Progress') THEN

            v_change_notes := NEW.reopening_reason;
            v_action_type := 'Reopening';

        ELSE
            v_change_notes := NEW.resolution_notes;
            v_action_type := 'Status Change';
        END IF;

        INSERT INTO finance.financial_period_follow_up_history (
            follow_up_id,
            previous_status,
            new_status,
            changed_by,
            change_notes,
            action_type
        )
        VALUES (
            NEW.follow_up_id,
            OLD.follow_up_status,
            NEW.follow_up_status,
            v_employee_id,
            v_change_notes,
            v_action_type
        );
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.log_follow_up_status_change() OWNER TO postgres;

--
-- TOC entry 664 (class 1255 OID 37745)
-- Name: process_approved_bank_statement_reopening(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.process_approved_bank_statement_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        UPDATE finance.bank_statement_closures
        SET closure_status = 'Reopened'
        WHERE statement_reference = NEW.statement_reference
          AND closure_status = 'Closed';

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Statement is not currently closed or cannot be reopened.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.process_approved_bank_statement_reopening() OWNER TO postgres;

--
-- TOC entry 662 (class 1255 OID 37572)
-- Name: process_approved_supplier_payment_reversal(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.process_approved_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id INTEGER;
    v_payment_status VARCHAR(20);
BEGIN
    SELECT
        sp.supplier_payment_id,
        sp.payment_status
    INTO
        v_payment_id,
        v_payment_status
    FROM finance.supplier_payment_reversals spr
    JOIN finance.supplier_payments sp
        ON sp.supplier_payment_id = spr.supplier_payment_id
    WHERE spr.reversal_id = NEW.reversal_id
    FOR UPDATE OF sp;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Reversal request or original payment not found.';
    END IF;

    IF NEW.approval_status = 'Approved' THEN

        IF v_payment_status <> 'Paid' THEN
            RAISE EXCEPTION
                'Only currently paid transactions can be reversed.';
        END IF;

        UPDATE finance.supplier_payments
        SET payment_status = 'Reversed'
        WHERE supplier_payment_id = v_payment_id;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.process_approved_supplier_payment_reversal() OWNER TO postgres;

--
-- TOC entry 661 (class 1255 OID 37546)
-- Name: process_supplier_payment_reversal(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.process_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    UPDATE finance.supplier_payments
    SET payment_status = 'Reversed'
    WHERE supplier_payment_id = NEW.supplier_payment_id;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.process_supplier_payment_reversal() OWNER TO postgres;

--
-- TOC entry 687 (class 1255 OID 37873)
-- Name: protect_bank_reconciliation_match_audit_fields(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_reconciliation_match_audit_fields() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.matching_status = NEW.matching_status THEN

        IF OLD.matched_by IS DISTINCT FROM NEW.matched_by
           OR OLD.matched_at IS DISTINCT FROM NEW.matched_at
           OR OLD.matching_notes IS DISTINCT FROM NEW.matching_notes THEN

            RAISE EXCEPTION
                'Matching audit metadata cannot be changed without an authorized reconciliation status transition.';
        END IF;

    ELSIF OLD.matching_status = 'Matched'
          AND NEW.matching_status = 'Reversed' THEN

        IF OLD.matched_by IS DISTINCT FROM NEW.matched_by
           OR OLD.matched_at IS DISTINCT FROM NEW.matched_at THEN

            RAISE EXCEPTION
                'Releasing a match must preserve its original matching officer and timestamp.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_bank_reconciliation_match_audit_fields() OWNER TO postgres;

--
-- TOC entry 685 (class 1255 OID 37869)
-- Name: protect_bank_reconciliation_match_deletion(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_reconciliation_match_deletion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Formal reconciliation matches cannot be deleted. Use the authorized correction and rematching workflow.';
END;
$$;


ALTER FUNCTION finance.protect_bank_reconciliation_match_deletion() OWNER TO postgres;

--
-- TOC entry 682 (class 1255 OID 37863)
-- Name: protect_bank_reconciliation_match_history(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_reconciliation_match_history() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Reconciliation match history is immutable. Updates and deletions are prohibited.';
END;
$$;


ALTER FUNCTION finance.protect_bank_reconciliation_match_history() OWNER TO postgres;

--
-- TOC entry 686 (class 1255 OID 37871)
-- Name: protect_bank_reconciliation_match_identity(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_reconciliation_match_identity() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.bank_transaction_id IS DISTINCT FROM NEW.bank_transaction_id
       OR OLD.supplier_payment_id IS DISTINCT FROM NEW.supplier_payment_id
       OR OLD.matched_amount IS DISTINCT FROM NEW.matched_amount THEN

        RAISE EXCEPTION
            'Original reconciliation match identity and amount are protected. Create a properly authorized reconciliation record instead.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_bank_reconciliation_match_identity() OWNER TO postgres;

--
-- TOC entry 671 (class 1255 OID 37714)
-- Name: protect_bank_statement_closure(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_statement_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Bank statement closure records cannot be deleted.';
    END IF;

    -- Permit an authorized reopening.
    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status = 'Reopened'
       AND NEW.closure_id = OLD.closure_id
       AND NEW.statement_reference = OLD.statement_reference
       AND NEW.bank_account_reference = OLD.bank_account_reference
       AND NEW.total_transactions = OLD.total_transactions
       AND NEW.matched_transactions = OLD.matched_transactions
       AND NEW.discrepancy_transactions = OLD.discrepancy_transactions
       AND NEW.unmatched_transactions = OLD.unmatched_transactions
       AND NEW.total_debits = OLD.total_debits
       AND NEW.total_credits = OLD.total_credits
       AND NEW.net_bank_movement = OLD.net_bank_movement
       AND NEW.closed_by = OLD.closed_by
       AND NEW.closure_notes IS NOT DISTINCT FROM OLD.closure_notes
       AND NEW.closed_at = OLD.closed_at
    THEN
        RETURN NEW;
    END IF;

    -- Permit reclosure only when a new cycle was recorded
    -- during the current transaction.
    IF OLD.closure_status = 'Reopened'
       AND NEW.closure_status = 'Closed'
       AND NEW.closure_id = OLD.closure_id
       AND NEW.statement_reference = OLD.statement_reference
       AND NEW.bank_account_reference = OLD.bank_account_reference
       AND NEW.total_transactions = OLD.total_transactions
       AND NEW.matched_transactions = OLD.matched_transactions
       AND NEW.discrepancy_transactions = OLD.discrepancy_transactions
       AND NEW.unmatched_transactions = OLD.unmatched_transactions
       AND NEW.total_debits = OLD.total_debits
       AND NEW.total_credits = OLD.total_credits
       AND NEW.net_bank_movement = OLD.net_bank_movement
       AND NEW.closed_by = OLD.closed_by
       AND NEW.closure_notes IS NOT DISTINCT FROM OLD.closure_notes
       AND NEW.closed_at = OLD.closed_at
       AND EXISTS (
           SELECT 1
           FROM finance.bank_statement_closure_cycles c
           WHERE c.closure_id = OLD.closure_id
             AND c.closed_at = transaction_timestamp()
       )
    THEN
        RETURN NEW;
    END IF;

    RAISE EXCEPTION
        'Closure records are protected. Only authorized reopening and reclosure are permitted.';
END;
$$;


ALTER FUNCTION finance.protect_bank_statement_closure() OWNER TO postgres;

--
-- TOC entry 672 (class 1255 OID 37815)
-- Name: protect_bank_statement_closure_cycle(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_statement_closure_cycle() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Bank statement closure-cycle history cannot be updated or deleted.';
END;
$$;


ALTER FUNCTION finance.protect_bank_statement_closure_cycle() OWNER TO postgres;

--
-- TOC entry 665 (class 1255 OID 37747)
-- Name: protect_bank_statement_reopening_audit(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_statement_reopening_audit() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Reopening audit records cannot be deleted.';
    END IF;

    IF OLD.approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Completed reopening decisions cannot be modified.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_bank_statement_reopening_audit() OWNER TO postgres;

--
-- TOC entry 668 (class 1255 OID 37783)
-- Name: protect_bank_transaction_correction_audit(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_transaction_correction_audit() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION
            'Bank transaction correction audit records cannot be deleted.';
    END IF;

    IF OLD.approval_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Completed correction decisions cannot be modified.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_bank_transaction_correction_audit() OWNER TO postgres;

--
-- TOC entry 673 (class 1255 OID 37839)
-- Name: protect_bank_transaction_deletion(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_bank_transaction_deletion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.reconciliation_status = 'Matched' THEN
        RAISE EXCEPTION
            'Matched bank transactions cannot be deleted. Preserve the financial audit trail.';
    END IF;

    RETURN OLD;
END;
$$;


ALTER FUNCTION finance.protect_bank_transaction_deletion() OWNER TO postgres;

--
-- TOC entry 689 (class 1255 OID 37989)
-- Name: protect_completed_period_checklist(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_completed_period_checklist() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.completion_status = 'Completed' THEN
        IF NEW.completion_status <> OLD.completion_status
           OR NEW.completed_by IS DISTINCT FROM OLD.completed_by
           OR NEW.completion_notes IS DISTINCT FROM OLD.completion_notes
           OR NEW.evidence_reference IS DISTINCT FROM OLD.evidence_reference
           OR NEW.completed_at IS DISTINCT FROM OLD.completed_at
        THEN
            RAISE EXCEPTION
                'Completed financial period controls cannot be modified directly. Use an authorized correction process.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_completed_period_checklist() OWNER TO postgres;

--
-- TOC entry 718 (class 1255 OID 38257)
-- Name: protect_customer_invoice(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_customer_invoice() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance'
    AS $$
BEGIN
    -- Protect invoice details after issuance.
    IF OLD.invoice_status <> 'Draft' THEN

        IF ROW(
            NEW.invoice_reference,
            NEW.order_id,
            NEW.customer_id,
            NEW.invoice_date,
            NEW.due_date,
            NEW.invoice_amount,
            NEW.currency_code,
            NEW.prepared_by,
            NEW.verified_by
        ) IS DISTINCT FROM ROW(
            OLD.invoice_reference,
            OLD.order_id,
            OLD.customer_id,
            OLD.invoice_date,
            OLD.due_date,
            OLD.invoice_amount,
            OLD.currency_code,
            OLD.prepared_by,
            OLD.verified_by
        ) THEN
            RAISE EXCEPTION
                'Issued invoice % is protected. Financial details cannot be changed.',
                OLD.invoice_reference;
        END IF;

    END IF;

    -- Invoice status changes require controlled authorization.
    IF NEW.invoice_status IS DISTINCT FROM OLD.invoice_status
       AND current_setting(
           'freesia.invoice_status_update',
           TRUE
       ) IS DISTINCT FROM 'authorized' THEN

        RAISE EXCEPTION
            'Direct invoice status changes are prohibited. Use the authorized invoice workflow.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_customer_invoice() OWNER TO postgres;

--
-- TOC entry 705 (class 1255 OID 38189)
-- Name: protect_customer_payment_verification(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_customer_payment_verification() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Protect payment identity and financial details.
    IF ROW(
        NEW.payment_reference,
        NEW.invoice_id,
        NEW.customer_id,
        NEW.payment_amount,
        NEW.currency_code,
        NEW.payment_method,
        NEW.recorded_by
    ) IS DISTINCT FROM ROW(
        OLD.payment_reference,
        OLD.invoice_id,
        OLD.customer_id,
        OLD.payment_amount,
        OLD.currency_code,
        OLD.payment_method,
        OLD.recorded_by
    ) THEN

        RAISE EXCEPTION
            'Payment financial details are protected and cannot be directly modified.';
    END IF;

    -- Preserve controlled payment-status workflows.
    IF (
        NEW.payment_status IS DISTINCT FROM OLD.payment_status
        OR NEW.verified_by IS DISTINCT FROM OLD.verified_by
        OR NEW.verification_date IS DISTINCT FROM OLD.verification_date
    ) THEN

        IF current_setting(
            'freesia.payment_verification',
            TRUE
        ) IS DISTINCT FROM 'authorized' THEN

            RAISE EXCEPTION
                'Payment verification fields must be changed through the controlled payment workflow.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_customer_payment_verification() OWNER TO postgres;

--
-- TOC entry 677 (class 1255 OID 38041)
-- Name: protect_financial_period_closure(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_financial_period_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.closure_status = 'Closed'
       AND OLD.closure_status <> 'Closed'
    THEN
        IF NOT EXISTS (
            SELECT 1
            FROM finance.financial_period_approvals
            WHERE period_closure_id = NEW.period_closure_id
              AND approval_stage = 'Final Closure'
              AND approval_status = 'Approved'
        ) THEN
            RAISE EXCEPTION
                'Financial period closure requires approved Final Closure authorization.';
        END IF;

        NEW.closed_at := CURRENT_TIMESTAMP;
    END IF;

    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status <> 'Closed'
    THEN
        RAISE EXCEPTION
            'Closed financial periods cannot be reopened directly. Use the authorized reopening process.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_financial_period_closure() OWNER TO postgres;

--
-- TOC entry 699 (class 1255 OID 38156)
-- Name: protect_follow_up_resolution_timestamp(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_follow_up_resolution_timestamp() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.resolved_at IS DISTINCT FROM OLD.resolved_at THEN

        RAISE EXCEPTION
            'The resolution timestamp cannot be changed after resolution. Reopen the follow-up through an authorized workflow first.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_follow_up_resolution_timestamp() OWNER TO postgres;

--
-- TOC entry 633 (class 1255 OID 37513)
-- Name: protect_paid_payment_audit_records(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_paid_payment_audit_records() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_id INTEGER;
    v_payment_status VARCHAR(20);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_payment_id := OLD.supplier_payment_id;
    ELSE
        v_payment_id := OLD.supplier_payment_id;
    END IF;

    SELECT payment_status
    INTO v_payment_status
    FROM finance.supplier_payments
    WHERE supplier_payment_id = v_payment_id;

    IF v_payment_status IN ('Paid', 'Reversed') THEN
        RAISE EXCEPTION
            'Payment approval and evidence records are protected for Paid and Reversed transactions.';
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_paid_payment_audit_records() OWNER TO postgres;

--
-- TOC entry 692 (class 1255 OID 37995)
-- Name: protect_period_control_review_decision(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_period_control_review_decision() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.review_status IN ('Approved', 'Rejected') THEN

        IF NEW.review_status IS DISTINCT FROM OLD.review_status
           OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
           OR NEW.reviewed_at IS DISTINCT FROM OLD.reviewed_at
           OR NEW.review_notes IS DISTINCT FROM OLD.review_notes
        THEN
            RAISE EXCEPTION
                'Finalized control review decisions and review evidence cannot be changed directly.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_period_control_review_decision() OWNER TO postgres;

--
-- TOC entry 675 (class 1255 OID 37837)
-- Name: protect_reconciled_bank_transaction(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_reconciled_bank_transaction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.reconciliation_status = 'Matched'
       AND (
            NEW.bank_account_reference IS DISTINCT FROM OLD.bank_account_reference
         OR NEW.statement_reference IS DISTINCT FROM OLD.statement_reference
         OR NEW.transaction_reference IS DISTINCT FROM OLD.transaction_reference
         OR NEW.transaction_date IS DISTINCT FROM OLD.transaction_date
         OR NEW.transaction_description IS DISTINCT FROM OLD.transaction_description
         OR NEW.transaction_type IS DISTINCT FROM OLD.transaction_type
         OR NEW.transaction_amount IS DISTINCT FROM OLD.transaction_amount
       )
       AND NOT EXISTS (
           SELECT 1
           FROM finance.bank_transaction_corrections bc
           WHERE bc.bank_transaction_id = OLD.bank_transaction_id
             AND bc.approval_status = 'Approved'
             AND bc.original_transaction_reference IS NOT DISTINCT FROM OLD.transaction_reference
             AND bc.original_transaction_date IS NOT DISTINCT FROM OLD.transaction_date
             AND bc.original_transaction_amount IS NOT DISTINCT FROM OLD.transaction_amount
             AND bc.original_transaction_description IS NOT DISTINCT FROM OLD.transaction_description
             AND NEW.transaction_reference IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_reference, bc.original_transaction_reference)
             AND NEW.transaction_date IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_date, bc.original_transaction_date)
             AND NEW.transaction_amount IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_amount, bc.original_transaction_amount)
             AND NEW.transaction_description IS NOT DISTINCT FROM
                 COALESCE(bc.proposed_transaction_description, bc.original_transaction_description)
       )
    THEN
        RAISE EXCEPTION
            'Matched bank transactions cannot be directly modified. Only approved, documented corrections are permitted.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.protect_reconciled_bank_transaction() OWNER TO postgres;

--
-- TOC entry 631 (class 1255 OID 37574)
-- Name: protect_supplier_payment_reversal_approval(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_supplier_payment_reversal_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Reversal approval audit records cannot be updated or deleted. Record a new authorized action instead.';
END;
$$;


ALTER FUNCTION finance.protect_supplier_payment_reversal_approval() OWNER TO postgres;

--
-- TOC entry 632 (class 1255 OID 37576)
-- Name: protect_supplier_payment_reversal_request(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.protect_supplier_payment_reversal_request() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'Supplier payment reversal requests cannot be updated or deleted. The original audit record must be preserved.';
END;
$$;


ALTER FUNCTION finance.protect_supplier_payment_reversal_request() OWNER TO postgres;

--
-- TOC entry 719 (class 1255 OID 38259)
-- Name: recalculate_customer_invoice_status(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.recalculate_customer_invoice_status() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_invoice finance.customer_invoices%ROWTYPE;
    v_verified_amount NUMERIC(12,2);
    v_new_status VARCHAR(50);
BEGIN
    SELECT *
    INTO v_invoice
    FROM finance.customer_invoices
    WHERE invoice_id = NEW.invoice_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN NEW;
    END IF;

    -- Draft and cancelled invoices are not recalculated.
    IF v_invoice.invoice_status IN ('Draft', 'Cancelled') THEN
        RETURN NEW;
    END IF;

    -- Calculate eligible independently verified payments.
    SELECT COALESCE(SUM(p.payment_amount), 0)
    INTO v_verified_amount
    FROM finance.customer_payments p
    JOIN core.employees e
      ON e.employee_id = p.verified_by
    WHERE p.invoice_id = NEW.invoice_id
      AND p.payment_status = 'Verified'
      AND p.verified_by <> p.recorded_by
      AND p.verification_date IS NOT NULL
      AND e.employment_status = 'Active'
      AND p.currency_code = v_invoice.currency_code;

    -- Determine the correct invoice status.
    IF v_verified_amount >= v_invoice.invoice_amount THEN
        v_new_status := 'Paid';

    ELSIF v_verified_amount > 0 THEN
        v_new_status := 'Partially Paid';

    ELSIF v_invoice.due_date IS NOT NULL
          AND v_invoice.due_date < CURRENT_DATE THEN
        v_new_status := 'Overdue';

    ELSE
        v_new_status := 'Issued';
    END IF;

    -- Authorize this controlled invoice status update.
    PERFORM set_config(
        'freesia.invoice_status_update',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_invoices
    SET invoice_status = v_new_status
    WHERE invoice_id = NEW.invoice_id
      AND invoice_status IS DISTINCT FROM v_new_status;

    PERFORM set_config(
        'freesia.invoice_status_update',
        'unauthorized',
        TRUE
    );

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.recalculate_customer_invoice_status() OWNER TO postgres;

--
-- TOC entry 712 (class 1255 OID 38261)
-- Name: reject_customer_payment(integer, integer, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.reject_customer_payment(p_payment_id integer, p_rejected_by integer, p_rejection_reason text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
BEGIN
    IF NULLIF(BTRIM(p_rejection_reason), '') IS NULL THEN
        RAISE EXCEPTION 'A payment rejection reason is required.';
    END IF;

    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Pending' THEN
        RAISE EXCEPTION 'Only Pending payments can be rejected.';
    END IF;

    IF v_payment.recorded_by = p_rejected_by THEN
        RAISE EXCEPTION
            'The payment recorder cannot reject their own payment.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_rejected_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'The rejecting employee must be active.';
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_rejected_by::TEXT,
        TRUE
    );

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET
        payment_status = 'Rejected',
        payment_notes = BTRIM(p_rejection_reason)
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;


ALTER FUNCTION finance.reject_customer_payment(p_payment_id integer, p_rejected_by integer, p_rejection_reason text) OWNER TO postgres;

--
-- TOC entry 702 (class 1255 OID 38162)
-- Name: reopen_financial_period_follow_up(character varying, integer, text); Type: PROCEDURE; Schema: finance; Owner: postgres
--

CREATE PROCEDURE finance.reopen_financial_period_follow_up(IN p_follow_up_reference character varying, IN p_employee_id integer, IN p_reopening_reason text)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_follow_up_id INTEGER;
    v_current_status VARCHAR(20);
BEGIN
    IF NULLIF(TRIM(p_reopening_reason), '') IS NULL THEN
        RAISE EXCEPTION 'Reopening reason is required.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_employee_id
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'Employee is not active or does not exist.';
    END IF;

    SELECT follow_up_id, follow_up_status
    INTO v_follow_up_id, v_current_status
    FROM finance.financial_period_follow_ups
    WHERE follow_up_reference = p_follow_up_reference
    FOR UPDATE;

    IF v_follow_up_id IS NULL THEN
        RAISE EXCEPTION 'Follow-up reference % does not exist.',
            p_follow_up_reference;
    END IF;

    IF v_current_status NOT IN ('Resolved', 'Closed') THEN
        RAISE EXCEPTION
            'Only Resolved or Closed follow-ups can be reopened. Current status: %',
            v_current_status;
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_employee_id::TEXT,
        TRUE
    );

    UPDATE finance.financial_period_follow_ups
    SET follow_up_status = 'In Progress',
        reopening_reason = p_reopening_reason
    WHERE follow_up_id = v_follow_up_id;

END;
$$;


ALTER PROCEDURE finance.reopen_financial_period_follow_up(IN p_follow_up_reference character varying, IN p_employee_id integer, IN p_reopening_reason text) OWNER TO postgres;

--
-- TOC entry 708 (class 1255 OID 38224)
-- Name: reverse_customer_payment(integer, integer, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core', 'sales'
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
    v_invoice finance.customer_invoices%ROWTYPE;
    v_order_status VARCHAR(50);
    v_remaining_verified_amount NUMERIC(12,2);
BEGIN
    IF NULLIF(BTRIM(p_reversal_reason), '') IS NULL THEN
        RAISE EXCEPTION 'A payment reversal reason is required.';
    END IF;

    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Verified' THEN
        RAISE EXCEPTION 'Only verified payments can be reversed.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_reversed_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'The reversing employee must be active.';
    END IF;

    SELECT *
    INTO v_invoice
    FROM finance.customer_invoices
    WHERE invoice_id = v_payment.invoice_id;

    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = v_invoice.order_id;

    IF v_order_status IN (
        'Ready for Production',
        'In Production',
        'Completed'
    ) THEN

        SELECT COALESCE(SUM(p.payment_amount), 0)
        INTO v_remaining_verified_amount
        FROM finance.customer_payments p
        JOIN core.employees e
          ON e.employee_id = p.verified_by
        WHERE p.invoice_id = v_payment.invoice_id
          AND p.payment_id <> p_payment_id
          AND p.payment_status = 'Verified'
          AND p.verified_by <> p.recorded_by
          AND p.verification_date IS NOT NULL
          AND e.employment_status = 'Active'
          AND p.currency_code = v_invoice.currency_code;

        IF v_remaining_verified_amount < v_invoice.invoice_amount THEN
            RAISE EXCEPTION
                'Reversal rejected: it would leave invoice % underpaid after production release.',
                v_invoice.invoice_reference;
        END IF;
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_reversed_by::TEXT,
        TRUE
    );

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET payment_status = 'Reversed',
        payment_notes = BTRIM(p_reversal_reason)
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;


ALTER FUNCTION finance.reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text) OWNER TO postgres;

--
-- TOC entry 690 (class 1255 OID 37991)
-- Name: review_period_reconciliation_control(integer, integer, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.review_period_reconciliation_control(p_checklist_id integer, p_reviewed_by integer, p_review_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_completed_by INTEGER;
    v_status VARCHAR(20);
    v_reviewer_status VARCHAR(20);
BEGIN
    SELECT
        completed_by,
        completion_status
    INTO
        v_completed_by,
        v_status
    FROM finance.financial_period_reconciliation_checklist
    WHERE checklist_id = p_checklist_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Checklist control % does not exist.',
            p_checklist_id;
    END IF;

    IF v_status <> 'Completed' THEN
        RAISE EXCEPTION
            'Only completed controls can be reviewed.';
    END IF;

    IF v_completed_by = p_reviewed_by THEN
        RAISE EXCEPTION
            'The reviewer must be different from the control completer.';
    END IF;

    IF p_review_notes IS NULL
       OR BTRIM(p_review_notes) = ''
    THEN
        RAISE EXCEPTION
            'Review notes are required.';
    END IF;

    SELECT employment_status
    INTO v_reviewer_status
    FROM core.employees
    WHERE employee_id = p_reviewed_by;

    IF v_reviewer_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Reviewer must be an active employee.';
    END IF;

    UPDATE finance.financial_period_reconciliation_checklist
    SET
        reviewed_by = p_reviewed_by,
        reviewed_at = CURRENT_TIMESTAMP,
        completion_notes = completion_notes
            || E'\nIndependent review: '
            || BTRIM(p_review_notes)
    WHERE checklist_id = p_checklist_id;

END;
$$;


ALTER FUNCTION finance.review_period_reconciliation_control(p_checklist_id integer, p_reviewed_by integer, p_review_notes text) OWNER TO postgres;

--
-- TOC entry 691 (class 1255 OID 37994)
-- Name: review_period_reconciliation_control(integer, integer, character varying, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.review_period_reconciliation_control(p_checklist_id integer, p_reviewed_by integer, p_review_decision character varying, p_review_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_completed_by INTEGER;
    v_status VARCHAR(20);
    v_reviewer_status VARCHAR(20);
    v_existing_review_status VARCHAR(20);
BEGIN
    SELECT
        completed_by,
        completion_status,
        review_status
    INTO
        v_completed_by,
        v_status,
        v_existing_review_status
    FROM finance.financial_period_reconciliation_checklist
    WHERE checklist_id = p_checklist_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Checklist control % does not exist.',
            p_checklist_id;
    END IF;

    IF v_status <> 'Completed' THEN
        RAISE EXCEPTION
            'Only completed controls can be reviewed.';
    END IF;

    IF v_existing_review_status <> 'Pending' THEN
        RAISE EXCEPTION
            'This control already has a review decision.';
    END IF;

    IF v_completed_by = p_reviewed_by THEN
        RAISE EXCEPTION
            'Reviewer must be different from the control completer.';
    END IF;

    IF p_review_decision NOT IN ('Approved', 'Rejected') THEN
        RAISE EXCEPTION
            'Review decision must be Approved or Rejected.';
    END IF;

    IF p_review_notes IS NULL
       OR BTRIM(p_review_notes) = ''
    THEN
        RAISE EXCEPTION
            'Review notes are required.';
    END IF;

    SELECT employment_status
    INTO v_reviewer_status
    FROM core.employees
    WHERE employee_id = p_reviewed_by;

    IF v_reviewer_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Reviewer must be an active employee.';
    END IF;

    UPDATE finance.financial_period_reconciliation_checklist
    SET
        reviewed_by = p_reviewed_by,
        reviewed_at = CURRENT_TIMESTAMP,
        review_status = p_review_decision,
        review_notes = BTRIM(p_review_notes)
    WHERE checklist_id = p_checklist_id;

END;
$$;


ALTER FUNCTION finance.review_period_reconciliation_control(p_checklist_id integer, p_reviewed_by integer, p_review_decision character varying, p_review_notes text) OWNER TO postgres;

--
-- TOC entry 698 (class 1255 OID 38154)
-- Name: set_follow_up_resolution_timestamp(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.set_follow_up_resolution_timestamp() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.follow_up_status IN ('Resolved', 'Closed')
       AND OLD.follow_up_status NOT IN ('Resolved', 'Closed') THEN

        NEW.resolved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.set_follow_up_resolution_timestamp() OWNER TO postgres;

--
-- TOC entry 697 (class 1255 OID 38123)
-- Name: set_follow_up_updated_at(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.set_follow_up_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.set_follow_up_updated_at() OWNER TO postgres;

--
-- TOC entry 693 (class 1255 OID 38037)
-- Name: submit_financial_period_for_review(integer, integer, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.submit_financial_period_for_review(p_period_closure_id integer, p_submitted_by integer, p_submission_notes text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_employee_status VARCHAR(20);
    v_incomplete_controls INTEGER;
BEGIN
    SELECT
        closure_status,
        prepared_by
    INTO
        v_period_status,
        v_prepared_by
    FROM finance.financial_period_closures
    WHERE period_closure_id = p_period_closure_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Financial period does not exist.';
    END IF;

    IF v_period_status <> 'Draft' THEN
        RAISE EXCEPTION
            'Only Draft financial periods can be submitted.';
    END IF;

    IF p_submitted_by = v_prepared_by THEN
        RAISE EXCEPTION
            'The preparer cannot submit their own period for independent review.';
    END IF;

    IF p_submission_notes IS NULL
       OR BTRIM(p_submission_notes) = ''
    THEN
        RAISE EXCEPTION
            'Submission notes are required.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = p_submitted_by;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Submission officer must be an active employee.';
    END IF;

    SELECT COUNT(*)
    INTO v_incomplete_controls
    FROM finance.financial_period_reconciliation_checklist
    WHERE period_closure_id = p_period_closure_id
      AND is_mandatory = TRUE
      AND (
          completion_status <> 'Completed'
          OR review_status <> 'Approved'
      );

    IF v_incomplete_controls > 0 THEN
        RAISE EXCEPTION
            'Period submission blocked. % mandatory controls remain incomplete or unapproved.',
            v_incomplete_controls;
    END IF;

    UPDATE finance.financial_period_closures
    SET
        closure_status = 'Under Review',
        submitted_at = CURRENT_TIMESTAMP,
        closure_notes = COALESCE(closure_notes, '')
            || E'\nSubmission notes: '
            || BTRIM(p_submission_notes)
    WHERE period_closure_id = p_period_closure_id;

END;
$$;


ALTER FUNCTION finance.submit_financial_period_for_review(p_period_closure_id integer, p_submitted_by integer, p_submission_notes text) OWNER TO postgres;

--
-- TOC entry 659 (class 1255 OID 37516)
-- Name: sync_approved_payment_details(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.sync_approved_payment_details() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_status VARCHAR(20);
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        -- Lock the payment record
        SELECT payment_status
        INTO v_payment_status
        FROM finance.supplier_payments
        WHERE supplier_payment_id = NEW.supplier_payment_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Supplier payment does not exist.';
        END IF;

        -- Prevent adding a new approval after payment completion
        IF TG_OP = 'INSERT' AND v_payment_status = 'Paid' THEN
            RAISE EXCEPTION
                'Cannot create a new approval for an already completed payment.';
        END IF;

        -- Synchronize approval details automatically
        UPDATE finance.supplier_payments
        SET
            approved_by = NEW.action_by,
            approval_date = NEW.action_date
        WHERE supplier_payment_id = NEW.supplier_payment_id;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.sync_approved_payment_details() OWNER TO postgres;

--
-- TOC entry 688 (class 1255 OID 37988)
-- Name: update_period_bank_reconciliation_control(integer, integer, text, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.update_period_bank_reconciliation_control(p_period_closure_id integer, p_completed_by integer, p_completion_notes text, p_evidence_reference text) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_bank_result VARCHAR(50);
BEGIN
    SELECT bank_control_result
    INTO v_bank_result
    FROM finance.vw_financial_period_bank_reconciliation
    WHERE period_closure_id = p_period_closure_id;

    IF v_bank_result IS NULL THEN
        RAISE EXCEPTION
            'Bank reconciliation control was not found for this financial period.';
    END IF;

    IF v_bank_result <> 'READY FOR REVIEW' THEN
        RAISE EXCEPTION
            'Bank reconciliation is not ready. Current result: %',
            v_bank_result;
    END IF;

    UPDATE finance.financial_period_reconciliation_checklist
    SET
        completion_status = 'Completed',
        completed_by = p_completed_by,
        completion_notes = p_completion_notes,
        evidence_reference = p_evidence_reference,
        completed_at = CURRENT_TIMESTAMP
    WHERE period_closure_id = p_period_closure_id
      AND control_reference = 'MEC-001'
      AND completion_status IN ('Pending', 'In Progress');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Checklist control is missing or is already completed.';
    END IF;
END;
$$;


ALTER FUNCTION finance.update_period_bank_reconciliation_control(p_period_closure_id integer, p_completed_by integer, p_completion_notes text, p_evidence_reference text) OWNER TO postgres;

--
-- TOC entry 695 (class 1255 OID 38073)
-- Name: validate_approval_authority(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_approval_authority() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_employee_status VARCHAR(20);
    v_grantor_status VARCHAR(20);
BEGIN
    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = NEW.employee_id;

    IF v_employee_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Approval authority can only be assigned to an active employee.';
    END IF;

    SELECT employment_status
    INTO v_grantor_status
    FROM core.employees
    WHERE employee_id = NEW.granted_by;

    IF v_grantor_status IS DISTINCT FROM 'Active' THEN
        RAISE EXCEPTION
            'Authority must be granted by an active employee.';
    END IF;

    IF NEW.employee_id = NEW.granted_by THEN
        RAISE EXCEPTION
            'An employee cannot grant approval authority to themselves.';
    END IF;

    IF NEW.authorized_until IS NOT NULL
       AND NEW.authorized_until < NEW.authorized_from
    THEN
        RAISE EXCEPTION
            'Authorization end date cannot precede its start date.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_approval_authority() OWNER TO postgres;

--
-- TOC entry 666 (class 1255 OID 37679)
-- Name: validate_bank_reconciliation_match(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_reconciliation_match() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_bank_type VARCHAR(20);
    v_bank_amount NUMERIC(14,2);
    v_bank_reference VARCHAR(100);
    v_payment_amount NUMERIC(14,2);
    v_payment_status VARCHAR(20);
    v_payment_reference VARCHAR(50);
    v_employee_status VARCHAR(50);
BEGIN
    SELECT
        transaction_type,
        transaction_amount,
        transaction_reference
    INTO
        v_bank_type,
        v_bank_amount,
        v_bank_reference
    FROM finance.bank_statement_transactions
    WHERE bank_transaction_id = NEW.bank_transaction_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Bank transaction does not exist.';
    END IF;

    SELECT
        payment_amount,
        payment_status,
        payment_reference
    INTO
        v_payment_amount,
        v_payment_status,
        v_payment_reference
    FROM finance.supplier_payments
    WHERE supplier_payment_id = NEW.supplier_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Supplier payment does not exist.';
    END IF;

    SELECT employment_status
    INTO v_employee_status
    FROM core.employees
    WHERE employee_id = NEW.matched_by;

    IF NOT FOUND OR v_employee_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only active employees can register bank reconciliation matches.';
    END IF;

    IF v_bank_type <> 'Debit' THEN
        RAISE EXCEPTION
            'Only bank debit transactions can match supplier payments.';
    END IF;

    IF v_payment_status <> 'Paid' THEN
        RAISE EXCEPTION
            'Only Paid supplier payments can be reconciled.';
    END IF;

    IF v_bank_amount <> v_payment_amount
       OR NEW.matched_amount <> v_payment_amount THEN
        RAISE EXCEPTION
            'Bank amount and ERP payment amount must match exactly.';
    END IF;

    IF v_bank_reference <> 'BANK-TRF-' ||
       REPLACE(v_payment_reference, 'SPAY-DEMO-', '') THEN
        RAISE EXCEPTION
            'Bank reference does not correspond to the ERP payment.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_reconciliation_match() OWNER TO postgres;

--
-- TOC entry 663 (class 1255 OID 37712)
-- Name: validate_bank_statement_closure(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_closure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total INTEGER;
    v_matched INTEGER;
    v_discrepancies INTEGER;
    v_unmatched INTEGER;
    v_debits NUMERIC(14,2);
    v_credits NUMERIC(14,2);
    v_net NUMERIC(14,2);
BEGIN
    SELECT
        COUNT(*),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Matched'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Discrepancy'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Unmatched'
        ),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Debit'
        ), 0),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Credit'
        ), 0),
        COALESCE(SUM(
            CASE
                WHEN transaction_type = 'Debit'
                THEN transaction_amount
                ELSE -transaction_amount
            END
        ), 0)
    INTO
        v_total, v_matched, v_discrepancies, v_unmatched,
        v_debits, v_credits, v_net
    FROM finance.bank_statement_transactions
    WHERE statement_reference = NEW.statement_reference
      AND bank_account_reference = NEW.bank_account_reference;

    IF v_total = 0 THEN
        RAISE EXCEPTION 'Cannot close an empty bank statement.';
    END IF;

    IF v_matched <> v_total
       OR v_discrepancies > 0
       OR v_unmatched > 0 THEN
        RAISE EXCEPTION
            'Statement cannot be closed: unresolved transactions exist.';
    END IF;

    NEW.total_transactions := v_total;
    NEW.matched_transactions := v_matched;
    NEW.discrepancy_transactions := v_discrepancies;
    NEW.unmatched_transactions := v_unmatched;
    NEW.total_debits := v_debits;
    NEW.total_credits := v_credits;
    NEW.net_bank_movement := v_net;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_closure() OWNER TO postgres;

--
-- TOC entry 681 (class 1255 OID 37811)
-- Name: validate_bank_statement_closure_cycle(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_closure_cycle() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employment_status VARCHAR(50);
    v_next_cycle INTEGER;
    v_total INTEGER;
    v_matched INTEGER;
    v_discrepancies INTEGER;
    v_unmatched INTEGER;
    v_debits NUMERIC(14,2);
    v_credits NUMERIC(14,2);
    v_net NUMERIC(14,2);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE closure_id = NEW.closure_id
      AND statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND OR v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Only a formally reopened statement can enter a new closure cycle.';
    END IF;

    SELECT employment_status
    INTO v_employment_status
    FROM core.employees
    WHERE employee_id = NEW.closed_by;

    IF NOT FOUND OR v_employment_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only active employees can close bank statements.';
    END IF;

    IF NEW.closure_notes IS NULL
       OR LENGTH(TRIM(NEW.closure_notes)) < 15 THEN
        RAISE EXCEPTION
            'Meaningful closure notes of at least 15 characters are required.';
    END IF;

    SELECT COALESCE(MAX(cycle_number), 1) + 1
    INTO v_next_cycle
    FROM finance.bank_statement_closure_cycles
    WHERE closure_id = NEW.closure_id;

    IF NEW.cycle_number <> v_next_cycle THEN
        RAISE EXCEPTION
            'Invalid closure cycle. Expected cycle number %.',
            v_next_cycle;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM finance.bank_transaction_corrections bc
        JOIN finance.bank_statement_transactions bst
          ON bst.bank_transaction_id = bc.bank_transaction_id
        WHERE bst.statement_reference = NEW.statement_reference
          AND bc.approval_status = 'Pending'
    ) THEN
        RAISE EXCEPTION
            'Reclosure rejected: pending bank transaction corrections remain.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM finance.bank_statement_reopenings br
        WHERE br.statement_reference = NEW.statement_reference
          AND br.approval_status = 'Pending'
    ) THEN
        RAISE EXCEPTION
            'Reclosure rejected: a reopening request is still pending.';
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Matched'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Discrepancy'
        ),
        COUNT(*) FILTER (
            WHERE reconciliation_status = 'Unmatched'
        ),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Debit'
        ), 0),
        COALESCE(SUM(transaction_amount) FILTER (
            WHERE transaction_type = 'Credit'
        ), 0),
        COALESCE(SUM(
            CASE
                WHEN transaction_type = 'Debit'
                THEN transaction_amount
                ELSE -transaction_amount
            END
        ), 0)
    INTO
        v_total, v_matched, v_discrepancies, v_unmatched,
        v_debits, v_credits, v_net
    FROM finance.bank_statement_transactions
    WHERE statement_reference = NEW.statement_reference;

    IF v_total = 0
       OR v_matched <> v_total
       OR v_discrepancies > 0
       OR v_unmatched > 0 THEN
        RAISE EXCEPTION
            'Reclosure rejected: statement contains unresolved transactions.';
    END IF;

    NEW.total_transactions := v_total;
    NEW.matched_transactions := v_matched;
    NEW.discrepancy_transactions := v_discrepancies;
    NEW.unmatched_transactions := v_unmatched;
    NEW.total_debits := v_debits;
    NEW.total_credits := v_credits;
    NEW.net_bank_movement := v_net;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_closure_cycle() OWNER TO postgres;

--
-- TOC entry 669 (class 1255 OID 37785)
-- Name: validate_bank_statement_reclosure(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_reclosure() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Original statement closure record not found.';
    END IF;

    IF v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Only a formally reopened statement can be closed again.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_reclosure() OWNER TO postgres;

--
-- TOC entry 667 (class 1255 OID 37743)
-- Name: validate_bank_statement_reopening(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employee_status VARCHAR(50);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Bank statement closure record not found.';
    END IF;

    IF TG_OP = 'INSERT' THEN

        IF v_closure_status <> 'Closed' THEN
            RAISE EXCEPTION
                'Only closed statements can be reopened.';
        END IF;

        IF NEW.reopening_reason IS NULL
           OR LENGTH(TRIM(NEW.reopening_reason)) < 15 THEN
            RAISE EXCEPTION
                'A meaningful reopening reason of at least 15 characters is required.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.requested_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can request statement reopening.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM finance.bank_statement_reopenings br
            WHERE br.statement_reference = NEW.statement_reference
              AND br.approval_status = 'Pending'
        ) THEN
            RAISE EXCEPTION
                'A pending reopening request already exists.';
        END IF;

        NEW.approval_status := 'Pending';
        NEW.approved_by := NULL;
        NEW.approved_at := NULL;

    ELSIF TG_OP = 'UPDATE' THEN

        IF OLD.approval_status <> 'Pending' THEN
            RAISE EXCEPTION
                'Only pending reopening requests can be decided.';
        END IF;

        IF NEW.approval_status NOT IN ('Approved', 'Rejected') THEN
            RAISE EXCEPTION
                'Invalid reopening decision.';
        END IF;

        IF NEW.approved_by IS NULL
           OR NEW.approved_by = OLD.requested_by THEN
            RAISE EXCEPTION
                'The requester cannot approve their own request.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can approve or reject reopening requests.';
        END IF;

        IF NEW.approval_notes IS NULL
           OR LENGTH(TRIM(NEW.approval_notes)) = 0 THEN
            RAISE EXCEPTION
                'Approval or rejection notes are required.';
        END IF;

        NEW.statement_reference := OLD.statement_reference;
        NEW.reopening_reason := OLD.reopening_reason;
        NEW.requested_by := OLD.requested_by;
        NEW.requested_at := OLD.requested_at;
        NEW.approved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_reopening() OWNER TO postgres;

--
-- TOC entry 628 (class 1255 OID 37845)
-- Name: validate_bank_statement_reopening_status(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_reopening_status() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.closure_status = 'Closed'
       AND NEW.closure_status = 'Reopened'
       AND NOT EXISTS (
           SELECT 1
           FROM finance.bank_statement_reopenings br
           WHERE br.statement_reference = OLD.statement_reference
             AND br.approval_status = 'Approved'
             AND br.approved_at = transaction_timestamp()
       )
    THEN
        RAISE EXCEPTION
            'A closed statement can only be reopened through an approved reopening request.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_reopening_status() OWNER TO postgres;

--
-- TOC entry 634 (class 1255 OID 37841)
-- Name: validate_bank_statement_transaction_insert(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_transaction_insert() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    SELECT closure_status
    INTO v_closure_status
    FROM finance.bank_statement_closures
    WHERE statement_reference = NEW.statement_reference
      AND bank_account_reference = NEW.bank_account_reference
    FOR UPDATE;

    IF v_closure_status = 'Closed' THEN
        RAISE EXCEPTION
            'Cannot add transactions to a closed bank statement. Obtain authorization to reopen the statement first.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_transaction_insert() OWNER TO postgres;

--
-- TOC entry 626 (class 1255 OID 37843)
-- Name: validate_bank_statement_transaction_update(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_statement_transaction_update() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
BEGIN
    IF NEW.statement_reference IS DISTINCT FROM OLD.statement_reference
       OR NEW.bank_account_reference IS DISTINCT FROM OLD.bank_account_reference
    THEN
        SELECT closure_status
        INTO v_closure_status
        FROM finance.bank_statement_closures
        WHERE statement_reference = NEW.statement_reference
          AND bank_account_reference = NEW.bank_account_reference
        FOR UPDATE;

        IF v_closure_status = 'Closed' THEN
            RAISE EXCEPTION
                'Transactions cannot be moved into a closed bank statement.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_statement_transaction_update() OWNER TO postgres;

--
-- TOC entry 676 (class 1255 OID 37779)
-- Name: validate_bank_transaction_correction(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_bank_transaction_correction() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_closure_status VARCHAR(20);
    v_employee_status VARCHAR(50);
    v_reference VARCHAR(100);
    v_date DATE;
    v_amount NUMERIC(14,2);
    v_description TEXT;
BEGIN
    SELECT
        bsc.closure_status,
        bst.transaction_reference,
        bst.transaction_date,
        bst.transaction_amount,
        bst.transaction_description
    INTO
        v_closure_status,
        v_reference,
        v_date,
        v_amount,
        v_description
    FROM finance.bank_statement_transactions bst
    JOIN finance.bank_statement_closures bsc
      ON bsc.statement_reference = bst.statement_reference
     AND bsc.bank_account_reference = bst.bank_account_reference
    WHERE bst.bank_transaction_id = NEW.bank_transaction_id
    FOR UPDATE OF bsc;

    IF NOT FOUND OR v_closure_status <> 'Reopened' THEN
        RAISE EXCEPTION
            'Corrections require a formally reopened bank statement.';
    END IF;

    IF TG_OP = 'INSERT' THEN

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.requested_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can request bank transaction corrections.';
        END IF;

        NEW.original_transaction_reference := v_reference;
        NEW.original_transaction_date := v_date;
        NEW.original_transaction_amount := v_amount;
        NEW.original_transaction_description := v_description;

        IF NEW.proposed_transaction_reference IS NOT DISTINCT FROM v_reference
           AND NEW.proposed_transaction_date IS NOT DISTINCT FROM v_date
           AND NEW.proposed_transaction_amount IS NOT DISTINCT FROM v_amount
           AND NEW.proposed_transaction_description IS NOT DISTINCT FROM v_description
        THEN
            RAISE EXCEPTION
                'A correction request must propose at least one actual change.';
        END IF;

        NEW.approval_status := 'Pending';
        NEW.approved_by := NULL;
        NEW.approved_at := NULL;

    ELSIF TG_OP = 'UPDATE' THEN

        IF OLD.approval_status <> 'Pending' THEN
            RAISE EXCEPTION
                'Only pending correction requests can be decided.';
        END IF;

        IF NEW.approval_status NOT IN ('Approved', 'Rejected') THEN
            RAISE EXCEPTION
                'A correction must be approved or rejected.';
        END IF;

        IF NEW.approved_by IS NULL
           OR NEW.approved_by = OLD.requested_by THEN
            RAISE EXCEPTION
                'The requester cannot approve their own correction.';
        END IF;

        SELECT employment_status
        INTO v_employee_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF NOT FOUND OR v_employee_status <> 'Active' THEN
            RAISE EXCEPTION
                'Only active employees can approve or reject bank corrections.';
        END IF;

        IF NEW.approval_notes IS NULL
           OR LENGTH(TRIM(NEW.approval_notes)) = 0 THEN
            RAISE EXCEPTION
                'Approval or rejection notes are required for audit purposes.';
        END IF;

        NEW.bank_transaction_id := OLD.bank_transaction_id;
        NEW.correction_reference := OLD.correction_reference;
        NEW.correction_reason := OLD.correction_reason;

        NEW.original_transaction_reference := OLD.original_transaction_reference;
        NEW.proposed_transaction_reference := OLD.proposed_transaction_reference;

        NEW.original_transaction_date := OLD.original_transaction_date;
        NEW.proposed_transaction_date := OLD.proposed_transaction_date;

        NEW.original_transaction_amount := OLD.original_transaction_amount;
        NEW.proposed_transaction_amount := OLD.proposed_transaction_amount;

        NEW.original_transaction_description := OLD.original_transaction_description;
        NEW.proposed_transaction_description := OLD.proposed_transaction_description;

        NEW.requested_by := OLD.requested_by;
        NEW.requested_at := OLD.requested_at;
        NEW.approved_at := CURRENT_TIMESTAMP;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_bank_transaction_correction() OWNER TO postgres;

--
-- TOC entry 696 (class 1255 OID 38034)
-- Name: validate_financial_period_approval(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_financial_period_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_period_status VARCHAR(20);
    v_prepared_by INTEGER;
    v_approver_status VARCHAR(20);
    v_unapproved_controls INTEGER;
    v_authority_count INTEGER;
BEGIN
    SELECT closure_status, prepared_by
    INTO v_period_status, v_prepared_by
    FROM finance.financial_period_closures
    WHERE period_closure_id = NEW.period_closure_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Financial period does not exist.';
    END IF;

    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approved_by IS NULL THEN
            RAISE EXCEPTION 'Approver is required for approval.';
        END IF;

        IF NEW.approved_by = v_prepared_by THEN
            RAISE EXCEPTION
                'Period preparer cannot approve their own financial period.';
        END IF;

        SELECT employment_status
        INTO v_approver_status
        FROM core.employees
        WHERE employee_id = NEW.approved_by;

        IF v_approver_status IS DISTINCT FROM 'Active' THEN
            RAISE EXCEPTION 'Approver must be an active employee.';
        END IF;

        SELECT COUNT(*)
        INTO v_authority_count
        FROM finance.approval_authorities
        WHERE employee_id = NEW.approved_by
          AND approval_stage = NEW.approval_stage
          AND is_active = TRUE
          AND authorized_from <= CURRENT_DATE
          AND (
              authorized_until IS NULL
              OR authorized_until >= CURRENT_DATE
          )
          AND (
              period_closure_id IS NULL
              OR period_closure_id = NEW.period_closure_id
          );

        IF v_authority_count = 0 THEN
            RAISE EXCEPTION
                'Employee % has no valid authority for approval stage % and this financial period.',
                NEW.approved_by,
                NEW.approval_stage;
        END IF;

        IF NEW.approval_stage = 'Financial Review'
           AND v_period_status <> 'Under Review'
        THEN
            RAISE EXCEPTION
                'Financial Review requires a period in Under Review status.';
        END IF;

        IF NEW.approval_stage IN ('Management Approval', 'Final Closure')
           AND v_period_status <> 'Approved'
        THEN
            RAISE EXCEPTION
                'Management Approval and Final Closure require an Approved period.';
        END IF;

        IF NEW.approval_stage = 'Final Closure' THEN

            SELECT COUNT(*)
            INTO v_unapproved_controls
            FROM finance.financial_period_reconciliation_checklist
            WHERE period_closure_id = NEW.period_closure_id
              AND is_mandatory = TRUE
              AND (
                  completion_status <> 'Completed'
                  OR review_status <> 'Approved'
              );

            IF v_unapproved_controls > 0 THEN
                RAISE EXCEPTION
                    'Final closure requires all mandatory controls to be completed and independently approved.';
            END IF;

        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_financial_period_approval() OWNER TO postgres;

--
-- TOC entry 694 (class 1255 OID 38043)
-- Name: validate_financial_period_approval_sequence(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_financial_period_approval_sequence() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approval_stage = 'Management Approval'
           AND NOT EXISTS (
               SELECT 1
               FROM finance.financial_period_approvals
               WHERE period_closure_id = NEW.period_closure_id
                 AND approval_stage = 'Financial Review'
                 AND approval_status = 'Approved'
           )
        THEN
            RAISE EXCEPTION
                'Management Approval requires an approved Financial Review.';
        END IF;

        IF NEW.approval_stage = 'Final Closure'
           AND NOT EXISTS (
               SELECT 1
               FROM finance.financial_period_approvals
               WHERE period_closure_id = NEW.period_closure_id
                 AND approval_stage = 'Management Approval'
                 AND approval_status = 'Approved'
           )
        THEN
            RAISE EXCEPTION
                'Final Closure requires an approved Management Approval.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_financial_period_approval_sequence() OWNER TO postgres;

--
-- TOC entry 700 (class 1255 OID 38158)
-- Name: validate_follow_up_reopening(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_follow_up_reopening() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.follow_up_status IN ('Resolved', 'Closed')
       AND NEW.follow_up_status IN ('Open', 'In Progress') THEN

        IF NULLIF(TRIM(NEW.reopening_reason), '') IS NULL THEN
            RAISE EXCEPTION
                'A reopening reason is required when reopening a resolved or closed follow-up.';
        END IF;

        NEW.resolved_at := NULL;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_follow_up_reopening() OWNER TO postgres;

--
-- TOC entry 656 (class 1255 OID 37507)
-- Name: validate_supplier_payment_amount(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_supplier_payment_amount() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_invoice_amount NUMERIC(12,2);
    v_supplier_id INTEGER;
    v_verification_status VARCHAR(20);
    v_existing_commitments NUMERIC(12,2);
BEGIN
    -- Lock and validate the supplier invoice
    SELECT
        invoice_amount,
        supplier_id,
        verification_status
    INTO
        v_invoice_amount,
        v_supplier_id,
        v_verification_status
    FROM finance.supplier_invoices
    WHERE supplier_invoice_id = NEW.supplier_invoice_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Supplier invoice % does not exist.',
            NEW.supplier_invoice_id;
    END IF;

    IF v_verification_status <> 'Verified' THEN
        RAISE EXCEPTION
            'Payment cannot be recorded against an unverified invoice.';
    END IF;

    IF NEW.supplier_id <> v_supplier_id THEN
        RAISE EXCEPTION
            'Payment supplier does not match the invoice supplier.';
    END IF;

    -- Count existing active payment commitments
    SELECT COALESCE(SUM(payment_amount), 0)
    INTO v_existing_commitments
    FROM finance.supplier_payments
    WHERE supplier_invoice_id = NEW.supplier_invoice_id
      AND payment_status NOT IN ('Rejected', 'Reversed')
      AND supplier_payment_id IS DISTINCT FROM
          NEW.supplier_payment_id;

    -- Prevent overpayment
    IF v_existing_commitments + NEW.payment_amount
        > v_invoice_amount THEN

        RAISE EXCEPTION
            'Payment rejected. Invoice amount: %, existing commitments: %, new payment: %.',
            v_invoice_amount,
            v_existing_commitments,
            NEW.payment_amount;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_supplier_payment_amount() OWNER TO postgres;

--
-- TOC entry 658 (class 1255 OID 37511)
-- Name: validate_supplier_payment_approval(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_supplier_payment_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.approval_status NOT IN (
        'Approved',
        'Rejected',
        'Returned for Revision'
    ) THEN
        RAISE EXCEPTION
            'Invalid payment approval decision.';
    END IF;

    IF NEW.action_by IS NULL THEN
        RAISE EXCEPTION
            'An approving officer must be recorded.';
    END IF;

    IF NEW.action_date IS NULL THEN
        RAISE EXCEPTION
            'The approval decision date must be recorded.';
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.approval_status IS DISTINCT FROM NEW.approval_status
    THEN
        RAISE EXCEPTION
            'An existing approval decision cannot be overwritten. Record a new authorization decision instead.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_supplier_payment_approval() OWNER TO postgres;

--
-- TOC entry 657 (class 1255 OID 37509)
-- Name: validate_supplier_payment_authorization(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_supplier_payment_authorization() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.payment_status = 'Paid' THEN

        -- Require an approved payment authorization
        IF NOT EXISTS (
            SELECT 1
            FROM finance.supplier_payment_approvals spa
            WHERE spa.supplier_payment_id =
                  NEW.supplier_payment_id
              AND spa.approval_status = 'Approved'
        ) THEN
            RAISE EXCEPTION
                'Payment rejected: approved payment authorization is required.';
        END IF;

        -- Require supporting payment evidence
        IF NOT EXISTS (
            SELECT 1
            FROM finance.supplier_payment_evidence spe
            WHERE spe.supplier_payment_id =
                  NEW.supplier_payment_id
        ) THEN
            RAISE EXCEPTION
                'Payment rejected: payment evidence is required.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_supplier_payment_authorization() OWNER TO postgres;

--
-- TOC entry 660 (class 1255 OID 37544)
-- Name: validate_supplier_payment_reversal(); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.validate_supplier_payment_reversal() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment_status VARCHAR(20);
BEGIN
    SELECT payment_status
    INTO v_payment_status
    FROM finance.supplier_payments
    WHERE supplier_payment_id = NEW.supplier_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Supplier payment does not exist.';
    END IF;

    IF v_payment_status <> 'Paid' THEN
        RAISE EXCEPTION
            'Only completed payments can be reversed. Current status: %.',
            v_payment_status;
    END IF;

    IF NEW.reversal_reason IS NULL
       OR NEW.reversal_reason = '' THEN
        RAISE EXCEPTION
            'A reversal reason is required.';
    END IF;

    IF NEW.recorded_by IS NULL THEN
        RAISE EXCEPTION
            'The employee recording the reversal is required.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION finance.validate_supplier_payment_reversal() OWNER TO postgres;

--
-- TOC entry 703 (class 1255 OID 38188)
-- Name: verify_customer_payment(integer, integer); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
BEGIN
    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Pending' THEN
        RAISE EXCEPTION
            'Only Pending payments can be verified.';
    END IF;

    IF v_payment.recorded_by = p_verified_by THEN
        RAISE EXCEPTION
            'The payment recorder cannot verify their own payment.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_verified_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION
            'Verifier must be an active employee.';
    END IF;

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET
        payment_status = 'Verified',
        verified_by = p_verified_by,
        verification_date = CURRENT_TIMESTAMP
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;


ALTER FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer) OWNER TO postgres;

--
-- TOC entry 707 (class 1255 OID 38216)
-- Name: verify_customer_payment(integer, integer, text); Type: FUNCTION; Schema: finance; Owner: postgres
--

CREATE FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'finance', 'core'
    AS $$
DECLARE
    v_payment finance.customer_payments%ROWTYPE;
BEGIN
    IF NULLIF(BTRIM(p_verification_note), '') IS NULL THEN
        RAISE EXCEPTION
            'A verification reason is required.';
    END IF;

    SELECT *
    INTO v_payment
    FROM finance.customer_payments
    WHERE payment_id = p_payment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payment ID % does not exist.', p_payment_id;
    END IF;

    IF v_payment.payment_status <> 'Pending' THEN
        RAISE EXCEPTION 'Only Pending payments can be verified.';
    END IF;

    IF v_payment.recorded_by = p_verified_by THEN
        RAISE EXCEPTION
            'The payment recorder cannot verify their own payment.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_verified_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'Verifier must be an active employee.';
    END IF;

    PERFORM set_config(
        'freesia.employee_id',
        p_verified_by::TEXT,
        TRUE
    );

    PERFORM set_config(
        'freesia.payment_verification',
        'authorized',
        TRUE
    );

    UPDATE finance.customer_payments
    SET
        payment_status = 'Verified',
        verified_by = p_verified_by,
        verification_date = CURRENT_TIMESTAMP,
        payment_notes = BTRIM(p_verification_note)
    WHERE payment_id = p_payment_id;

    PERFORM set_config(
        'freesia.payment_verification',
        'unauthorized',
        TRUE
    );
END;
$$;


ALTER FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text) OWNER TO postgres;

--
-- TOC entry 654 (class 1255 OID 37410)
-- Name: execute_quality_release(integer, integer); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.execute_quality_release(p_quality_release_id integer, p_executed_by integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_release RECORD;
    v_batch RECORD;
    v_employee RECORD;
    v_source_location RECORD;
    v_destination_location RECORD;
    v_source_storage RECORD;
    v_source_balance RECORD;

    v_stock_movement_id INTEGER;
BEGIN
    -- 1. Lock the quality release.
    SELECT *
    INTO v_release
    FROM inventory.quality_releases
    WHERE quality_release_id = p_quality_release_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality release % does not exist.',
            p_quality_release_id;
    END IF;

    IF v_release.release_status <> 'Approved' THEN
        RAISE EXCEPTION
            'Only Approved quality releases can be executed. Current status: %.',
            v_release.release_status;
    END IF;

    IF v_release.stock_movement_id IS NOT NULL THEN
        RAISE EXCEPTION
            'This quality release already has a stock movement.';
    END IF;

    -- 2. Verify the executing employee.
    SELECT job_title, employment_status
    INTO v_employee
    FROM core.employees
    WHERE employee_id = p_executed_by;

    IF NOT FOUND
       OR v_employee.job_title <> 'Inventory Manager'
       OR v_employee.employment_status <> 'Active' THEN

        RAISE EXCEPTION
            'Only an active Inventory Manager can execute this release.';
    END IF;

    -- 3. Verify the linked approval.
    IF NOT EXISTS (
        SELECT 1
        FROM inventory.inventory_approvals
        WHERE inventory_approval_id =
              v_release.inventory_approval_id
          AND reference_type = 'Quality Release'
          AND reference_id = p_quality_release_id
          AND approval_status = 'Approved'
    ) THEN
        RAISE EXCEPTION
            'A valid Approved inventory authorization is required.';
    END IF;

    -- 4. Lock and validate the finished-goods stock batch.
    SELECT *
    INTO v_batch
    FROM inventory.stock_batches
    WHERE batch_id = v_release.stock_batch_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'The referenced stock batch does not exist.';
    END IF;

    IF v_batch.production_batch_id
       IS DISTINCT FROM v_release.production_batch_id THEN

        RAISE EXCEPTION
            'Stock batch does not belong to the requested production batch.';
    END IF;

    IF v_batch.item_id IS DISTINCT FROM (
        SELECT finished_item_id
        FROM production.production_batches
        WHERE production_batch_id =
              v_release.production_batch_id
    ) THEN
        RAISE EXCEPTION
            'Stock batch item does not match the production output item.';
    END IF;

    IF v_batch.batch_status NOT IN ('Quarantined', 'Available') THEN
        RAISE EXCEPTION
            'Stock batch status % does not permit quality release.',
            v_batch.batch_status;
    END IF;

    IF v_batch.expiry_date IS NOT NULL
       AND v_batch.expiry_date < CURRENT_DATE THEN

        RAISE EXCEPTION
            'Expired stock cannot be released.';
    END IF;

    IF v_batch.remaining_quantity < v_release.requested_quantity THEN
        RAISE EXCEPTION
            'Insufficient remaining batch quantity.';
    END IF;

    -- 5. Validate source and destination locations.
    SELECT *
    INTO v_source_location
    FROM inventory.storage_locations
    WHERE storage_location_id =
          v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_source_location.allows_available_stock IS DISTINCT FROM FALSE THEN

        RAISE EXCEPTION
            'The source location must be a restricted quarantine location.';
    END IF;

    SELECT *
    INTO v_destination_location
    FROM inventory.storage_locations
    WHERE storage_location_id =
          v_release.destination_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_destination_location.allows_available_stock IS DISTINCT FROM TRUE THEN

        RAISE EXCEPTION
            'The destination location must permit available stock.';
    END IF;

    -- 6. Lock and verify the physical batch quantity at source.
    SELECT *
    INTO v_source_storage
    FROM inventory.batch_storage
    WHERE batch_id = v_release.stock_batch_id
      AND storage_location_id = v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND
       OR v_source_storage.quantity_stored <
          v_release.requested_quantity THEN

        RAISE EXCEPTION
            'Insufficient physical batch quantity at the source location.';
    END IF;

    -- 7. Lock and verify the source stock balance.
    SELECT *
    INTO v_source_balance
    FROM inventory.stock_balances
    WHERE item_id = v_batch.item_id
      AND storage_location_id = v_release.source_location_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Source stock balance does not exist.';
    END IF;

    IF v_source_balance.quantity_reserved <> 0
       OR v_source_balance.quantity_on_hand <
          v_release.requested_quantity THEN

        RAISE EXCEPTION
            'Source stock balance is insufficient or contains reserved stock.';
    END IF;

    -- 8. Reduce source batch storage.
    UPDATE inventory.batch_storage
    SET
        quantity_stored =
            quantity_stored - v_release.requested_quantity,
        last_updated = CURRENT_TIMESTAMP
    WHERE batch_storage_id =
          v_source_storage.batch_storage_id;

    -- 9. Add quantity to destination batch storage.
    INSERT INTO inventory.batch_storage (
        batch_id,
        storage_location_id,
        quantity_stored,
        last_updated
    )
    VALUES (
        v_release.stock_batch_id,
        v_release.destination_location_id,
        v_release.requested_quantity,
        CURRENT_TIMESTAMP
    )
    ON CONFLICT (batch_id, storage_location_id)
    DO UPDATE SET
        quantity_stored =
            inventory.batch_storage.quantity_stored
            + EXCLUDED.quantity_stored,
        last_updated = CURRENT_TIMESTAMP;

    -- 10. Reduce source stock balance.
    UPDATE inventory.stock_balances
    SET quantity_on_hand =
        quantity_on_hand - v_release.requested_quantity
    WHERE stock_balance_id =
          v_source_balance.stock_balance_id;

    -- 11. Add quantity to destination stock balance.
    INSERT INTO inventory.stock_balances (
        item_id,
        storage_location_id,
        quantity_on_hand,
        quantity_reserved
    )
    VALUES (
        v_batch.item_id,
        v_release.destination_location_id,
        v_release.requested_quantity,
        0
    )
    ON CONFLICT (item_id, storage_location_id)
    DO UPDATE SET
        quantity_on_hand =
            inventory.stock_balances.quantity_on_hand
            + EXCLUDED.quantity_on_hand;

    -- 12. Make the batch globally Available.
    -- Quarantine stock remains unavailable through location rules.
    UPDATE inventory.stock_batches
    SET batch_status = 'Available'
    WHERE batch_id = v_release.stock_batch_id;

    -- 13. Record exactly one physical Transfer.
    INSERT INTO inventory.stock_movements (
        item_id,
        movement_type,
        quantity,
        from_location_id,
        to_location_id,
        movement_date,
        reference_type,
        reference_id,
        movement_reason,
        recorded_by,
        batch_id
    )
    VALUES (
        v_batch.item_id,
        'Transfer',
        v_release.requested_quantity,
        v_release.source_location_id,
        v_release.destination_location_id,
        CURRENT_TIMESTAMP,
        'Quality Release',
        p_quality_release_id,
        'Approved quality release from quarantine to available storage.',
        p_executed_by,
        v_release.stock_batch_id
    )
    RETURNING stock_movement_id
    INTO v_stock_movement_id;

    -- 14. Complete and link the quality release.
    UPDATE inventory.quality_releases
    SET
        release_status = 'Released',
        executed_by = p_executed_by,
        released_at = CURRENT_TIMESTAMP,
        stock_movement_id = v_stock_movement_id
    WHERE quality_release_id = p_quality_release_id;

    RETURN v_stock_movement_id;

END;
$$;


ALTER FUNCTION inventory.execute_quality_release(p_quality_release_id integer, p_executed_by integer) OWNER TO postgres;

--
-- TOC entry 630 (class 1255 OID 37428)
-- Name: post_goods_receipt(integer, integer); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.post_goods_receipt(p_receipt_id integer, p_recorded_by integer) RETURNS integer
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_receipt RECORD;
    v_line RECORD;
    v_batch_id INTEGER;
    v_location_id INTEGER;
    v_location_allows_stock BOOLEAN;
    v_batch_count INTEGER := 0;
    v_line_count INTEGER := 0;
BEGIN
    -- Lock the receipt to prevent simultaneous posting.
    SELECT *
    INTO v_receipt
    FROM inventory.goods_receipts
    WHERE goods_receipt_id = p_receipt_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Goods receipt % does not exist.', p_receipt_id;
    END IF;

    IF v_receipt.posting_status = 'Posted' THEN
        RAISE EXCEPTION 'Goods receipt % has already been posted.', p_receipt_id;
    END IF;

    IF v_receipt.receipt_status <> 'Received'
       OR v_receipt.inspection_status NOT IN ('Passed', 'Partially Passed') THEN
        RAISE EXCEPTION 'Receipt must be received and inspected before posting.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM inventory.goods_receipt_items
        WHERE goods_receipt_id = p_receipt_id
    ) THEN
        RAISE EXCEPTION 'Goods receipt has no item lines.';
    END IF;

    -- Validate all receipt lines before changing inventory.
    IF EXISTS (
        SELECT 1
        FROM inventory.goods_receipt_items gri
        LEFT JOIN finance.purchase_order_items poi
          ON poi.purchase_order_item_id = gri.purchase_order_item_id
        WHERE gri.goods_receipt_id = p_receipt_id
          AND (
              poi.purchase_order_item_id IS NULL
              OR poi.purchase_order_id <> v_receipt.purchase_order_id
              OR gri.received_quantity <= 0
              OR gri.accepted_quantity < 0
              OR gri.rejected_quantity < 0
              OR gri.received_quantity <>
                 gri.accepted_quantity + gri.rejected_quantity
              OR gri.received_quantity > poi.ordered_quantity
          )
    ) THEN
        RAISE EXCEPTION
            'Receipt lines contain invalid quantities or purchase-order references.';
    END IF;

    FOR v_line IN
        SELECT *
        FROM inventory.goods_receipt_items
        WHERE goods_receipt_id = p_receipt_id
        ORDER BY goods_receipt_item_id
    LOOP
        v_line_count := v_line_count + 1;

        -- Determine the normal storage location.
        v_location_id := CASE v_line.item_id
            WHEN 1 THEN 2  -- Rice
            WHEN 3 THEN 2  -- Cooking Oil
            WHEN 2 THEN 1  -- Chicken
            WHEN 5 THEN 4  -- Food Containers
            WHEN 6 THEN 4  -- Product Labels
            ELSE NULL
        END;

        IF v_location_id IS NULL THEN
            RAISE EXCEPTION
                'No approved storage mapping exists for item %.',
                v_line.item_id;
        END IF;

        -- Post accepted goods.
        IF v_line.accepted_quantity > 0 THEN

            SELECT allows_available_stock
            INTO v_location_allows_stock
            FROM inventory.storage_locations
            WHERE storage_location_id = v_location_id;

            IF NOT FOUND OR NOT v_location_allows_stock THEN
                RAISE EXCEPTION
                    'Accepted stock destination % does not permit available stock.',
                    v_location_id;
            END IF;

            INSERT INTO inventory.stock_batches (
                item_id,
                goods_receipt_item_id,
                batch_number,
                received_date,
                batch_quantity,
                remaining_quantity,
                batch_status
            )
            VALUES (
                v_line.item_id,
                v_line.goods_receipt_item_id,
                v_receipt.receipt_reference || '-GRI-' ||
                    v_line.goods_receipt_item_id || '-ACC',
                CURRENT_DATE,
                v_line.accepted_quantity,
                v_line.accepted_quantity,
                'Available'
            )
            RETURNING batch_id INTO v_batch_id;

            INSERT INTO inventory.batch_storage (
                batch_id,
                storage_location_id,
                quantity_stored
            )
            VALUES (
                v_batch_id,
                v_location_id,
                v_line.accepted_quantity
            );

            INSERT INTO inventory.stock_balances (
                item_id,
                storage_location_id,
                quantity_on_hand,
                quantity_reserved,
                quantity_available
            )
            VALUES (
                v_line.item_id,
                v_location_id,
                v_line.accepted_quantity,
                0,
                v_line.accepted_quantity
            )
            ON CONFLICT (item_id, storage_location_id)
            DO UPDATE SET
                quantity_on_hand =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand,
                quantity_available =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand
                    - inventory.stock_balances.quantity_reserved,
                last_updated = CURRENT_TIMESTAMP;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                to_location_id,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by,
                batch_id
            )
            VALUES (
                v_line.item_id,
                'Receipt',
                v_line.accepted_quantity,
                v_location_id,
                'Goods Receipt',
                p_receipt_id,
                'Accepted supplier delivery: ' ||
                    v_receipt.receipt_reference,
                p_recorded_by,
                v_batch_id
            );

            v_batch_count := v_batch_count + 1;
        END IF;

        -- Post rejected goods into quarantine.
        IF v_line.rejected_quantity > 0 THEN

            SELECT allows_available_stock
            INTO v_location_allows_stock
            FROM inventory.storage_locations
            WHERE storage_location_id = 7;

            IF NOT FOUND OR v_location_allows_stock THEN
                RAISE EXCEPTION
                    'Quarantine location must not permit available stock.';
            END IF;

            INSERT INTO inventory.stock_batches (
                item_id,
                goods_receipt_item_id,
                batch_number,
                received_date,
                batch_quantity,
                remaining_quantity,
                batch_status
            )
            VALUES (
                v_line.item_id,
                v_line.goods_receipt_item_id,
                v_receipt.receipt_reference || '-GRI-' ||
                    v_line.goods_receipt_item_id || '-REJ',
                CURRENT_DATE,
                v_line.rejected_quantity,
                v_line.rejected_quantity,
                'Quarantined'
            )
            RETURNING batch_id INTO v_batch_id;

            INSERT INTO inventory.batch_storage (
                batch_id,
                storage_location_id,
                quantity_stored
            )
            VALUES (
                v_batch_id,
                7,
                v_line.rejected_quantity
            );

            INSERT INTO inventory.stock_balances (
                item_id,
                storage_location_id,
                quantity_on_hand,
                quantity_reserved,
                quantity_available
            )
            VALUES (
                v_line.item_id,
                7,
                v_line.rejected_quantity,
                0,
                0
            )
            ON CONFLICT (item_id, storage_location_id)
            DO UPDATE SET
                quantity_on_hand =
                    inventory.stock_balances.quantity_on_hand
                    + EXCLUDED.quantity_on_hand,
                quantity_available = 0,
                last_updated = CURRENT_TIMESTAMP;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                to_location_id,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by,
                batch_id
            )
            VALUES (
                v_line.item_id,
                'Receipt',
                v_line.rejected_quantity,
                7,
                'Goods Receipt',
                p_receipt_id,
                'Rejected supplier delivery: ' ||
                    v_receipt.receipt_reference,
                p_recorded_by,
                v_batch_id
            );

            v_batch_count := v_batch_count + 1;
        END IF;
    END LOOP;

    -- Mark receipt as posted only after all inventory updates succeed.
    UPDATE inventory.goods_receipts
    SET
        posting_status = 'Posted',
        posted_at = CURRENT_TIMESTAMP
    WHERE goods_receipt_id = p_receipt_id;

    RETURN v_batch_count;
END;
$$;


ALTER FUNCTION inventory.post_goods_receipt(p_receipt_id integer, p_recorded_by integer) OWNER TO postgres;

--
-- TOC entry 638 (class 1255 OID 37332)
-- Name: refresh_location_stock_availability(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.refresh_location_stock_availability() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.allows_available_stock IS DISTINCT FROM NEW.allows_available_stock THEN

        UPDATE inventory.stock_balances
        SET quantity_available =
            CASE
                WHEN NEW.allows_available_stock
                    THEN quantity_on_hand - quantity_reserved
                ELSE 0
            END,
            last_updated = CURRENT_TIMESTAMP
        WHERE storage_location_id = NEW.storage_location_id;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.refresh_location_stock_availability() OWNER TO postgres;

--
-- TOC entry 652 (class 1255 OID 37399)
-- Name: sync_quality_release_approval(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.sync_quality_release_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_new_release_status VARCHAR(30);
BEGIN
    IF NEW.reference_type <> 'Quality Release' THEN
        RETURN NEW;
    END IF;

    v_new_release_status :=
        CASE NEW.approval_status
            WHEN 'Pending' THEN 'Pending'
            WHEN 'Approved' THEN 'Approved'
            WHEN 'Rejected' THEN 'Rejected'
            WHEN 'Returned for Revision' THEN 'Pending'
            WHEN 'Cancelled' THEN 'Cancelled'
        END;

    UPDATE inventory.quality_releases
    SET release_status = v_new_release_status
    WHERE quality_release_id = NEW.reference_id
      AND release_status <> 'Released';

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.sync_quality_release_approval() OWNER TO postgres;

--
-- TOC entry 637 (class 1255 OID 37330)
-- Name: update_stock_balance_availability(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.update_stock_balance_availability() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_allows_available_stock BOOLEAN;
BEGIN
    SELECT allows_available_stock
    INTO v_allows_available_stock
    FROM inventory.storage_locations
    WHERE storage_location_id = NEW.storage_location_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Storage location % does not exist.',
            NEW.storage_location_id;
    END IF;

    NEW.quantity_available :=
        CASE
            WHEN v_allows_available_stock
                THEN NEW.quantity_on_hand - NEW.quantity_reserved
            ELSE 0
        END;

    NEW.last_updated := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.update_stock_balance_availability() OWNER TO postgres;

--
-- TOC entry 627 (class 1255 OID 37397)
-- Name: validate_quality_release_approval(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.validate_quality_release_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_release_submitted_by INTEGER;
    v_reviewer_job_title VARCHAR(100);
    v_reviewer_status VARCHAR(30);
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.reference_type = 'Quality Release'
           AND (
               NEW.reference_type IS DISTINCT FROM OLD.reference_type
               OR NEW.reference_id IS DISTINCT FROM OLD.reference_id
               OR NEW.submitted_by IS DISTINCT FROM OLD.submitted_by
           ) THEN
            RAISE EXCEPTION
                'Quality release approval reference and submitter cannot be changed.';
        END IF;
    END IF;

    IF NEW.reference_type <> 'Quality Release' THEN
        RETURN NEW;
    END IF;

    SELECT submitted_by
    INTO v_release_submitted_by
    FROM inventory.quality_releases
    WHERE quality_release_id = NEW.reference_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality release request % does not exist.',
            NEW.reference_id;
    END IF;

    IF NEW.submitted_by <> v_release_submitted_by THEN
        RAISE EXCEPTION
            'Approval submitter must match the quality release requester.';
    END IF;

    IF NEW.approval_status = 'Pending' THEN
        IF NEW.reviewed_by IS NOT NULL THEN
            RAISE EXCEPTION
                'Pending approvals cannot have a reviewer.';
        END IF;

        NEW.decision_date := NULL;
        RETURN NEW;
    END IF;

    IF NEW.reviewed_by IS NULL THEN
        RAISE EXCEPTION
            'A reviewer is required to make an approval decision.';
    END IF;

    IF NEW.reviewed_by = NEW.submitted_by THEN
        RAISE EXCEPTION
            'The requester cannot review their own request.';
    END IF;

    SELECT job_title, employment_status
    INTO v_reviewer_job_title, v_reviewer_status
    FROM core.employees
    WHERE employee_id = NEW.reviewed_by;

    IF v_reviewer_job_title <> 'Quality Control Manager'
       OR v_reviewer_status <> 'Active' THEN
        RAISE EXCEPTION
            'Only an active Quality Control Manager can review a quality release.';
    END IF;

    IF NEW.decision_date IS NULL THEN
        NEW.decision_date := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.validate_quality_release_approval() OWNER TO postgres;

--
-- TOC entry 650 (class 1255 OID 37392)
-- Name: validate_quality_release_batch(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.validate_quality_release_batch() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inspection_batch_id INTEGER;
    v_stock_production_batch_id INTEGER;
BEGIN
    SELECT production_batch_id
    INTO v_inspection_batch_id
    FROM production.quality_inspections
    WHERE inspection_id = NEW.inspection_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality inspection % does not exist.',
            NEW.inspection_id;
    END IF;

    SELECT production_batch_id
    INTO v_stock_production_batch_id
    FROM inventory.stock_batches
    WHERE batch_id = NEW.stock_batch_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Stock batch % does not exist.',
            NEW.stock_batch_id;
    END IF;

    IF v_inspection_batch_id
        IS DISTINCT FROM NEW.production_batch_id THEN
        RAISE EXCEPTION
            'Inspection does not belong to production batch %.',
            NEW.production_batch_id;
    END IF;

    IF v_stock_production_batch_id
        IS DISTINCT FROM NEW.production_batch_id THEN
        RAISE EXCEPTION
            'Stock batch does not belong to production batch %.',
            NEW.production_batch_id;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.validate_quality_release_batch() OWNER TO postgres;

--
-- TOC entry 653 (class 1255 OID 37408)
-- Name: validate_quality_release_execution(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.validate_quality_release_execution() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_executor_job_title VARCHAR(100);
    v_executor_status VARCHAR(30);
    v_approval_status VARCHAR(30);
BEGIN
    IF TG_OP = 'UPDATE'
       AND OLD.release_status = 'Released' THEN

        IF NEW.release_status IS DISTINCT FROM OLD.release_status
           OR NEW.executed_by IS DISTINCT FROM OLD.executed_by
           OR NEW.released_at IS DISTINCT FROM OLD.released_at
           OR NEW.stock_movement_id IS DISTINCT FROM OLD.stock_movement_id
           OR NEW.requested_quantity IS DISTINCT FROM OLD.requested_quantity
           OR NEW.source_location_id IS DISTINCT FROM OLD.source_location_id
           OR NEW.destination_location_id IS DISTINCT FROM OLD.destination_location_id
           OR NEW.stock_batch_id IS DISTINCT FROM OLD.stock_batch_id
           OR NEW.inspection_id IS DISTINCT FROM OLD.inspection_id
           OR NEW.production_batch_id IS DISTINCT FROM OLD.production_batch_id THEN

            RAISE EXCEPTION
                'A completed quality release cannot be modified.';
        END IF;
    END IF;

    IF NEW.release_status = 'Released' THEN

        IF TG_OP = 'INSERT'
           OR OLD.release_status IS DISTINCT FROM 'Approved' THEN

            RAISE EXCEPTION
                'Only an Approved quality release can be executed.';
        END IF;

        IF NEW.executed_by IS NULL
           OR NEW.released_at IS NULL
           OR NEW.stock_movement_id IS NULL THEN

            RAISE EXCEPTION
                'A released record requires an executor, release timestamp and stock movement.';
        END IF;

        SELECT job_title, employment_status
        INTO v_executor_job_title, v_executor_status
        FROM core.employees
        WHERE employee_id = NEW.executed_by;

        IF v_executor_job_title IS DISTINCT FROM 'Inventory Manager'
           OR v_executor_status IS DISTINCT FROM 'Active' THEN

            RAISE EXCEPTION
                'Only an active Inventory Manager can execute a quality release.';
        END IF;

        SELECT approval_status
        INTO v_approval_status
        FROM inventory.inventory_approvals
        WHERE inventory_approval_id = NEW.inventory_approval_id
          AND reference_type = 'Quality Release'
          AND reference_id = NEW.quality_release_id;

        IF v_approval_status IS DISTINCT FROM 'Approved' THEN
            RAISE EXCEPTION
                'The linked inventory approval must be Approved before execution.';
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.validate_quality_release_execution() OWNER TO postgres;

--
-- TOC entry 651 (class 1255 OID 37394)
-- Name: validate_quality_release_quantity(); Type: FUNCTION; Schema: inventory; Owner: postgres
--

CREATE FUNCTION inventory.validate_quality_release_quantity() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_inspection_result VARCHAR(30);
    v_quantity_passed NUMERIC(12,3);
    v_existing_commitments NUMERIC(12,3);
BEGIN
    -- Only active release requests consume passed quantity.
    IF NEW.release_status NOT IN (
        'Pending',
        'Approved',
        'Released'
    ) THEN
        RETURN NEW;
    END IF;

    -- Lock the inspection row to prevent concurrent over-release.
    SELECT
        inspection_result,
        quantity_passed
    INTO
        v_inspection_result,
        v_quantity_passed
    FROM production.quality_inspections
    WHERE inspection_id = NEW.inspection_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Quality inspection % does not exist.',
            NEW.inspection_id;
    END IF;

    IF v_inspection_result <> 'Passed'
       OR v_quantity_passed IS NULL THEN
        RAISE EXCEPTION
            'Release requires a passed quality inspection.';
    END IF;

    -- Count other pending, approved and completed releases.
    SELECT COALESCE(SUM(requested_quantity), 0)
    INTO v_existing_commitments
    FROM inventory.quality_releases
    WHERE inspection_id = NEW.inspection_id
      AND release_status IN (
          'Pending',
          'Approved',
          'Released'
      )
      AND (
          TG_OP = 'INSERT'
          OR quality_release_id <> NEW.quality_release_id
      );

    IF v_existing_commitments + NEW.requested_quantity
       > v_quantity_passed THEN
        RAISE EXCEPTION
            'Release quantity exceeds the remaining passed quantity. Passed: %, already committed: %, requested: %.',
            v_quantity_passed,
            v_existing_commitments,
            NEW.requested_quantity;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION inventory.validate_quality_release_quantity() OWNER TO postgres;

--
-- TOC entry 636 (class 1255 OID 37296)
-- Name: deduct_batch_ingredients_on_completion(); Type: FUNCTION; Schema: production; Owner: postgres
--

CREATE FUNCTION production.deduct_batch_ingredients_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_usage RECORD;
    v_batch RECORD;
    v_storage RECORD;

    v_remaining NUMERIC;
    v_batch_remaining NUMERIC;
    v_allocation NUMERIC;
    v_stock_unit_id INTEGER;
BEGIN
    -- Only process a transition into Completed.
    IF OLD.production_status IS DISTINCT FROM 'Completed'
       AND NEW.production_status = 'Completed' THEN

        -- Prevent duplicate batch deductions.
        IF EXISTS (
            SELECT 1
            FROM inventory.stock_movements
            WHERE reference_type = 'Production Batch'
              AND reference_id = NEW.production_batch_id
              AND movement_type = 'Issue'
        ) THEN
            RAISE EXCEPTION
                'Inventory has already been deducted for production batch %.',
                NEW.production_batch_id;
        END IF;

        -- A batch must have recorded ingredient consumption.
        IF NOT EXISTS (
            SELECT 1
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
        ) THEN
            RAISE EXCEPTION
                'Cannot complete batch %: no ingredient usage records exist.',
                NEW.production_batch_id;
        END IF;

        -- Reject invalid consumption records.
        IF EXISTS (
            SELECT 1
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
              AND (
                  actual_quantity < 0
                  OR recorded_by IS NULL
              )
        ) THEN
            RAISE EXCEPTION
                'Invalid ingredient usage: quantities must be non-negative and recorded_by must be supplied.';
        END IF;

        -- Process each ingredient and its recording employee.
        FOR v_usage IN
            SELECT
                item_id,
                unit_id,
                recorded_by,
                SUM(actual_quantity) AS total_quantity
            FROM production.ingredient_usage
            WHERE production_batch_id = NEW.production_batch_id
            GROUP BY item_id, unit_id, recorded_by
            ORDER BY item_id, recorded_by
        LOOP

            -- Confirm that consumption uses the inventory stock unit.
            SELECT stock_unit_id
            INTO v_stock_unit_id
            FROM inventory.items
            WHERE item_id = v_usage.item_id;

            IF v_usage.unit_id IS DISTINCT FROM v_stock_unit_id THEN
                RAISE EXCEPTION
                    'Unit mismatch for inventory item %.',
                    v_usage.item_id;
            END IF;

            v_remaining := v_usage.total_quantity;

            IF v_remaining = 0 THEN
                CONTINUE;
            END IF;

            -- Allocate from eligible stock batches in FEFO/FIFO order.
            FOR v_batch IN
                SELECT
                    b.batch_id,
                    b.remaining_quantity
                FROM inventory.stock_batches b
                WHERE b.item_id = v_usage.item_id
                  AND b.batch_status = 'Available'
                  AND b.remaining_quantity > 0
                  AND (
                      b.expiry_date IS NULL
                      OR b.expiry_date >= CURRENT_DATE
                  )
                ORDER BY
                    (b.expiry_date IS NULL),
                    b.expiry_date ASC NULLS LAST,
                    b.received_date,
                    b.batch_id
                FOR UPDATE OF b
            LOOP

                v_batch_remaining := v_batch.remaining_quantity;

                -- Find physical storage and matching stock balance.
                FOR v_storage IN
                    SELECT
                        bs.batch_storage_id,
                        bs.storage_location_id,
                        bs.quantity_stored,
                        bal.stock_balance_id,
                        bal.quantity_available
                    FROM inventory.batch_storage bs
                    JOIN inventory.stock_balances bal
                      ON bal.item_id = v_usage.item_id
                     AND bal.storage_location_id = bs.storage_location_id
                    WHERE bs.batch_id = v_batch.batch_id
                      AND bs.quantity_stored > 0
                      AND bal.quantity_available > 0
                    ORDER BY
                        bs.storage_location_id,
                        bs.batch_storage_id
                    FOR UPDATE OF bs, bal
                LOOP

                    EXIT WHEN v_remaining <= 0
                           OR v_batch_remaining <= 0;

                    v_allocation := LEAST(
                        v_remaining,
                        v_batch_remaining,
                        v_storage.quantity_stored,
                        v_storage.quantity_available
                    );

                    IF v_allocation > 0 THEN

                        -- Update physical batch storage.
                        UPDATE inventory.batch_storage
                        SET
                            quantity_stored = quantity_stored - v_allocation,
                            last_updated = CURRENT_TIMESTAMP
                        WHERE batch_storage_id =
                              v_storage.batch_storage_id;

                        -- Update inventory stock balance.
                        UPDATE inventory.stock_balances
                        SET
                            quantity_on_hand = quantity_on_hand - v_allocation,
                            last_updated = CURRENT_TIMESTAMP
                        WHERE stock_balance_id =
                              v_storage.stock_balance_id;

                        -- Update the stock batch traceability record.
                        UPDATE inventory.stock_batches
                        SET
                            remaining_quantity =
                                remaining_quantity - v_allocation,
                            batch_status = CASE
                                WHEN remaining_quantity - v_allocation = 0
                                THEN 'Depleted'
                                ELSE batch_status
                            END
                        WHERE batch_id = v_batch.batch_id;

                        -- Record the exact batch and location consumed.
                        INSERT INTO inventory.stock_movements (
                            item_id,
                            movement_type,
                            quantity,
                            from_location_id,
                            to_location_id,
                            movement_date,
                            reference_type,
                            reference_id,
                            movement_reason,
                            recorded_by,
                            batch_id
                        )
                        VALUES (
                            v_usage.item_id,
                            'Issue',
                            v_allocation,
                            v_storage.storage_location_id,
                            NULL,
                            CURRENT_TIMESTAMP,
                            'Production Batch',
                            NEW.production_batch_id,
                            'Ingredients consumed for production batch',
                            v_usage.recorded_by,
                            v_batch.batch_id
                        );

                        v_remaining :=
                            v_remaining - v_allocation;

                        v_batch_remaining :=
                            v_batch_remaining - v_allocation;

                    END IF;

                END LOOP;

                EXIT WHEN v_remaining <= 0;

            END LOOP;

            -- Never allow an untraceable or incomplete deduction.
            IF v_remaining > 0 THEN
                RAISE EXCEPTION
                    'Insufficient eligible traceable stock for item %. Shortage: %.',
                    v_usage.item_id,
                    v_remaining;
            END IF;

        END LOOP;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION production.deduct_batch_ingredients_on_completion() OWNER TO postgres;

--
-- TOC entry 635 (class 1255 OID 37067)
-- Name: deduct_ingredients_on_completion(); Type: FUNCTION; Schema: production; Owner: postgres
--

CREATE FUNCTION production.deduct_ingredients_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    ingredient RECORD;
    v_location_id INTEGER;
BEGIN
    IF NEW.production_status = 'Completed'
       AND OLD.production_status <> 'Completed' THEN

        IF EXISTS (
            SELECT 1
            FROM inventory.stock_movements
            WHERE reference_type = 'Production Order'
              AND reference_id = NEW.production_order_id
              AND movement_type = 'Issue'
        ) THEN
            RAISE EXCEPTION
            'Stock already deducted for this production order.';
        END IF;

        FOR ingredient IN
            SELECT
                item_id,
                SUM(actual_quantity) AS used_quantity,
                MIN(recorded_by) AS recorded_by
            FROM production.ingredient_usage
            WHERE production_order_id = NEW.production_order_id
              AND production_batch_id IS NULL
            GROUP BY item_id
        LOOP
            SELECT storage_location_id
            INTO v_location_id
            FROM inventory.stock_balances
            WHERE item_id = ingredient.item_id
              AND quantity_available >= ingredient.used_quantity
            ORDER BY quantity_available DESC
            LIMIT 1
            FOR UPDATE;

            IF NOT FOUND THEN
                RAISE EXCEPTION
                'Insufficient stock for item ID %',
                ingredient.item_id;
            END IF;

            IF ingredient.recorded_by IS NULL THEN
                RAISE EXCEPTION
                'Ingredient usage must have a recorded_by employee.';
            END IF;

            UPDATE inventory.stock_balances
            SET quantity_on_hand = quantity_on_hand - ingredient.used_quantity
            WHERE item_id = ingredient.item_id
              AND storage_location_id = v_location_id
              AND quantity_available >= ingredient.used_quantity;

            INSERT INTO inventory.stock_movements (
                item_id,
                movement_type,
                quantity,
                from_location_id,
                movement_date,
                reference_type,
                reference_id,
                movement_reason,
                recorded_by
            )
            VALUES (
                ingredient.item_id,
                'Issue',
                ingredient.used_quantity,
                v_location_id,
                CURRENT_TIMESTAMP,
                'Production Order',
                NEW.production_order_id,
                'Ingredients consumed for production',
                ingredient.recorded_by
            );
        END LOOP;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION production.deduct_ingredients_on_completion() OWNER TO postgres;

--
-- TOC entry 655 (class 1255 OID 37412)
-- Name: receive_finished_goods_on_completion(); Type: FUNCTION; Schema: production; Owner: postgres
--

CREATE FUNCTION production.receive_finished_goods_on_completion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_stock_unit_id INTEGER;
    v_item_active BOOLEAN;
    v_location_active BOOLEAN;
    v_allows_available_stock BOOLEAN;
    v_stock_batch_id INTEGER;
BEGIN

    IF OLD.production_status IS DISTINCT FROM 'Completed'
       AND NEW.production_status = 'Completed' THEN

        IF NEW.actual_quantity IS NULL
           OR NEW.actual_quantity <= 0 THEN
            RAISE EXCEPTION
                'Actual production quantity must be greater than zero.';
        END IF;

        SELECT stock_unit_id, is_active
        INTO v_stock_unit_id, v_item_active
        FROM inventory.items
        WHERE item_id = NEW.finished_item_id;

        IF NOT FOUND OR v_item_active IS NOT TRUE THEN
            RAISE EXCEPTION
                'Finished product does not exist or is inactive.';
        END IF;

        IF NEW.output_unit_id IS DISTINCT FROM v_stock_unit_id THEN
            RAISE EXCEPTION
                'Production output unit does not match inventory stock unit.';
        END IF;

        SELECT is_active, allows_available_stock
        INTO v_location_active, v_allows_available_stock
        FROM inventory.storage_locations
        WHERE storage_location_id = 7
        FOR SHARE;

        IF NOT FOUND
           OR v_location_active IS NOT TRUE
           OR v_allows_available_stock IS DISTINCT FROM FALSE THEN
            RAISE EXCEPTION
                'Quarantine location is not properly configured.';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM inventory.stock_batches
            WHERE production_batch_id = NEW.production_batch_id
        ) THEN
            RAISE EXCEPTION
                'Finished goods already registered for production batch %.',
                NEW.production_batch_id;
        END IF;

        -- Create finished-goods batch.
        INSERT INTO inventory.stock_batches (
            item_id,
            batch_number,
            manufacturing_date,
            received_date,
            batch_quantity,
            remaining_quantity,
            batch_status,
            production_batch_id
        )
        VALUES (
            NEW.finished_item_id,
            'FG-PB-' || NEW.production_batch_id,
            NEW.production_date,
            CURRENT_DATE,
            NEW.actual_quantity,
            NEW.actual_quantity,
            'Quarantined',
            NEW.production_batch_id
        )
        RETURNING batch_id INTO v_stock_batch_id;

        -- Record physical quarantine storage.
        INSERT INTO inventory.batch_storage (
            batch_id,
            storage_location_id,
            quantity_stored
        )
        VALUES (
            v_stock_batch_id,
            7,
            NEW.actual_quantity
        );

        -- Update quarantine inventory balance.
        INSERT INTO inventory.stock_balances (
            item_id,
            storage_location_id,
            quantity_on_hand,
            quantity_reserved
        )
        VALUES (
            NEW.finished_item_id,
            7,
            NEW.actual_quantity,
            0
        )
        ON CONFLICT (item_id, storage_location_id)
        DO UPDATE SET
            quantity_on_hand =
                inventory.stock_balances.quantity_on_hand
                + EXCLUDED.quantity_on_hand,
            last_updated = CURRENT_TIMESTAMP;

        -- Record the finished-goods receipt in the inventory ledger.
        INSERT INTO inventory.stock_movements (
            item_id,
            movement_type,
            quantity,
            to_location_id,
            movement_date,
            reference_type,
            reference_id,
            movement_reason,
            recorded_by,
            batch_id
        )
        VALUES (
            NEW.finished_item_id,
            'Receipt',
            NEW.actual_quantity,
            7,
            CURRENT_TIMESTAMP,
            'Production Batch',
            NEW.production_batch_id,
            'Finished goods received automatically upon production completion.',
            NEW.production_supervisor_id,
            v_stock_batch_id
        );

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION production.receive_finished_goods_on_completion() OWNER TO postgres;

--
-- TOC entry 716 (class 1255 OID 38245)
-- Name: apply_order_item_modification(integer, integer, integer, text, jsonb); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'sales', 'finance', 'core'
    AS $$
DECLARE
    v_request RECORD;
    v_old RECORD;
    v_new RECORD;
    v_key TEXT;
    v_field TEXT;
    v_old_value TEXT;
    v_new_value TEXT;
    v_quantity INTEGER;
    v_unit_price NUMERIC;

    v_allowed_fields TEXT[] := ARRAY[
        'meal_id',
        'quantity',
        'portion_description',
        'unit_price',
        'special_instructions',
        'mapping_id'
    ];
BEGIN
    IF p_change_reason IS NULL OR btrim(p_change_reason) = '' THEN
        RAISE EXCEPTION 'A modification reason is required.';
    END IF;

    IF p_changes IS NULL
       OR jsonb_typeof(p_changes) <> 'object'
       OR p_changes = '{}'::jsonb THEN
        RAISE EXCEPTION 'Provide at least one field to modify.';
    END IF;

    -- Validate permitted fields.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        IF NOT v_key = ANY(v_allowed_fields) THEN
            RAISE EXCEPTION 'Field "%" is not permitted.', v_key;
        END IF;
    END LOOP;

    -- Validate incoming values.
    IF p_changes ? 'quantity'
       AND (
           p_changes->'quantity' = 'null'::jsonb
           OR (p_changes->>'quantity')::INTEGER <= 0
       ) THEN
        RAISE EXCEPTION 'Quantity must be greater than zero.';
    END IF;

    IF p_changes ? 'meal_id'
       AND (
           p_changes->'meal_id' = 'null'::jsonb
           OR (p_changes->>'meal_id')::INTEGER <= 0
       ) THEN
        RAISE EXCEPTION 'Meal ID must be positive.';
    END IF;

    IF p_changes ? 'unit_price'
       AND (
           p_changes->'unit_price' = 'null'::jsonb
           OR (p_changes->>'unit_price')::NUMERIC < 0
       ) THEN
        RAISE EXCEPTION 'Unit price cannot be negative or NULL.';
    END IF;

    IF p_changes ? 'mapping_id'
       AND p_changes->'mapping_id' <> 'null'::jsonb
       AND (p_changes->>'mapping_id')::INTEGER <= 0 THEN
        RAISE EXCEPTION 'Mapping ID must be positive or NULL.';
    END IF;

    -- Retrieve and lock approved request.
    SELECT *
    INTO v_request
    FROM sales.order_modification_requests
    WHERE modification_id = p_modification_id
    FOR UPDATE;

    IF NOT FOUND OR v_request.approval_status <> 'Approved' THEN
        RAISE EXCEPTION 'An approved modification request is required.';
    END IF;

    IF v_request.approved_fields IS NULL
       OR jsonb_typeof(v_request.approved_fields) <> 'array'
       OR v_request.approved_fields = '[]'::jsonb THEN
        RAISE EXCEPTION 'The approved request has no valid approved fields.';
    END IF;

    -- Enforce approved field scope.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        IF NOT (v_request.approved_fields ? v_key) THEN
            RAISE EXCEPTION
                'Field "%" was not included in the approved modification scope.',
                v_key;
        END IF;
    END LOOP;

    -- Validate applying employee.
    IF NOT EXISTS (
        SELECT 1
        FROM core.employees
        WHERE employee_id = p_changed_by
          AND employment_status = 'Active'
    ) THEN
        RAISE EXCEPTION 'The applying employee must be active.';
    END IF;

    -- Validate independent approval.
    IF v_request.reviewed_by IS NULL
       OR v_request.reviewed_by = v_request.requested_by_employee
       OR NOT EXISTS (
           SELECT 1
           FROM core.employees
           WHERE employee_id = v_request.reviewed_by
             AND employment_status = 'Active'
       ) THEN
        RAISE EXCEPTION 'The approval record is invalid.';
    END IF;

    -- Retrieve and lock order item.
    SELECT *
    INTO v_old
    FROM sales.order_items
    WHERE order_item_id = p_order_item_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order item % does not exist.', p_order_item_id;
    END IF;

    IF v_old.order_id <> v_request.order_id THEN
        RAISE EXCEPTION 'The approved request belongs to another order.';
    END IF;

    IF v_old.modification_id IS NOT NULL
       AND v_old.modification_id <> p_modification_id THEN
        RAISE EXCEPTION
            'This item is already linked to another modification request.';
    END IF;

    -- Calculate resulting quantity and price.
    v_quantity := CASE
        WHEN p_changes ? 'quantity'
            THEN (p_changes->>'quantity')::INTEGER
        ELSE v_old.quantity
    END;

    v_unit_price := CASE
        WHEN p_changes ? 'unit_price'
            THEN (p_changes->>'unit_price')::NUMERIC
        ELSE v_old.unit_price
    END;

    -- Authorize controlled update.
    PERFORM set_config(
        'freesia.order_modification_authorized',
        'authorized',
        TRUE
    );

    UPDATE sales.order_items AS oi
    SET
        meal_id = CASE
            WHEN p_changes ? 'meal_id'
                THEN (p_changes->>'meal_id')::INTEGER
            ELSE oi.meal_id
        END,

        quantity = v_quantity,

        portion_description = CASE
            WHEN p_changes ? 'portion_description'
                THEN p_changes->>'portion_description'
            ELSE oi.portion_description
        END,

        unit_price = v_unit_price,

        special_instructions = CASE
            WHEN p_changes ? 'special_instructions'
                THEN p_changes->>'special_instructions'
            ELSE oi.special_instructions
        END,

        mapping_id = CASE
            WHEN p_changes ? 'mapping_id'
                THEN (p_changes->>'mapping_id')::INTEGER
            ELSE oi.mapping_id
        END,

        modification_id = p_modification_id

    WHERE oi.order_item_id = p_order_item_id
    RETURNING * INTO v_new;

    PERFORM set_config(
        'freesia.order_modification_authorized',
        '',
        TRUE
    );

    -- Audit explicitly requested field changes.
    FOR v_key IN SELECT jsonb_object_keys(p_changes)
    LOOP
        v_field := v_key;

        v_old_value := to_jsonb(v_old)->>v_field;
        v_new_value := to_jsonb(v_new)->>v_field;

        IF v_old_value IS DISTINCT FROM v_new_value THEN
            INSERT INTO sales.order_audit_log (
                order_id,
                action_type,
                field_name,
                old_value,
                new_value,
                change_reason,
                changed_by,
                changed_at,
                modification_id
            )
            VALUES (
                v_old.order_id,
                'Updated',
                'order_item_id=' || p_order_item_id || '.' || v_field,
                v_old_value,
                v_new_value,
                p_change_reason,
                p_changed_by,
                CURRENT_TIMESTAMP,
                p_modification_id
            );
        END IF;
    END LOOP;

    -- Audit automatically generated line total separately.
    IF v_old.line_total IS DISTINCT FROM v_new.line_total THEN
        INSERT INTO sales.order_audit_log (
            order_id,
            action_type,
            field_name,
            old_value,
            new_value,
            change_reason,
            changed_by,
            changed_at,
            modification_id
        )
        VALUES (
            v_old.order_id,
            'Updated',
            'order_item_id=' || p_order_item_id || '.line_total',
            v_old.line_total::TEXT,
            v_new.line_total::TEXT,
            'Automatically recalculated following approved order item modification: '
                || p_change_reason,
            p_changed_by,
            CURRENT_TIMESTAMP,
            p_modification_id
        );
    END IF;

    RAISE NOTICE
        'Order item % updated under approved request %.',
        p_order_item_id,
        p_modification_id;
END;
$$;


ALTER FUNCTION sales.apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb) OWNER TO postgres;

--
-- TOC entry 704 (class 1255 OID 38191)
-- Name: enforce_order_status_transition(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.enforce_order_status_transition() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_invoice_count INTEGER;
    v_unpaid_invoice_count INTEGER;
BEGIN
    -- Ignore updates that do not change the status
    IF NEW.order_status IS NOT DISTINCT FROM OLD.order_status THEN
        RETURN NEW;
    END IF;

    -- Enforce the permitted business workflow
    IF NOT (
        (OLD.order_status = 'Pending'
            AND NEW.order_status IN ('Under Review', 'Cancelled'))

        OR (OLD.order_status = 'Under Review'
            AND NEW.order_status IN ('Confirmed', 'Pending', 'Cancelled'))

        OR (OLD.order_status = 'Confirmed'
            AND NEW.order_status IN (
                'Awaiting Payment',
                'Ready for Production',
                'Cancelled'
            ))

        OR (OLD.order_status = 'Awaiting Payment'
            AND NEW.order_status IN (
                'Ready for Production',
                'Cancelled'
            ))

        OR (OLD.order_status = 'Ready for Production'
            AND NEW.order_status IN ('In Production', 'Cancelled'))

        OR (OLD.order_status = 'In Production'
            AND NEW.order_status IN ('Completed', 'Cancelled'))
    ) THEN
        RAISE EXCEPTION
            'Invalid order status transition: % to %.',
            OLD.order_status,
            NEW.order_status;
    END IF;

    -- Require full payment before production release
    IF NEW.order_status = 'Ready for Production' THEN

        SELECT COUNT(*)
        INTO v_invoice_count
        FROM finance.customer_invoices
        WHERE order_id = NEW.order_id
          AND invoice_status NOT IN ('Draft', 'Cancelled');

        IF v_invoice_count = 0 THEN
            RAISE EXCEPTION
                'Production release rejected: no eligible customer invoice exists for order %.',
                NEW.order_reference;
        END IF;

        -- Check each eligible invoice independently
        SELECT COUNT(*)
        INTO v_unpaid_invoice_count
        FROM finance.customer_invoices ci
        WHERE ci.order_id = NEW.order_id
          AND ci.invoice_status NOT IN ('Draft', 'Cancelled')
          AND ci.invoice_amount > COALESCE(
              (
                  SELECT SUM(cp.payment_amount)
                  FROM finance.customer_payments cp
                  JOIN core.employees e
                    ON e.employee_id = cp.verified_by
                  WHERE cp.invoice_id = ci.invoice_id
                    AND cp.currency_code = ci.currency_code
                    AND cp.payment_status = 'Verified'
                    AND cp.verified_by IS NOT NULL
                    AND cp.verified_by <> cp.recorded_by
                    AND cp.verification_date IS NOT NULL
                    AND e.employment_status = 'Active'
              ),
              0
          );

        IF v_unpaid_invoice_count > 0 THEN
            RAISE EXCEPTION
                'Production release rejected: order % has % invoice(s) without sufficient independently verified payments.',
                NEW.order_reference,
                v_unpaid_invoice_count;
        END IF;

    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.enforce_order_status_transition() OWNER TO postgres;

--
-- TOC entry 715 (class 1255 OID 38265)
-- Name: log_delivery_status_change(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.log_delivery_status_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_changed_by INTEGER;
BEGIN
    IF NEW.delivery_status IS DISTINCT FROM OLD.delivery_status THEN

        v_changed_by :=
            NULLIF(current_setting('freesia.employee_id', TRUE), '')::INTEGER;

        IF v_changed_by IS NULL THEN
            RAISE EXCEPTION
                'An employee identity is required to record a delivery status change.';
        END IF;

        IF NEW.delivery_notes IS NULL
           OR LENGTH(TRIM(NEW.delivery_notes)) = 0 THEN
            RAISE EXCEPTION
                'A reason must be provided for every delivery status change.';
        END IF;

        INSERT INTO sales.delivery_status_history (
            delivery_id,
            previous_status,
            new_status,
            status_reason,
            changed_by
        )
        VALUES (
            NEW.delivery_id,
            OLD.delivery_status,
            NEW.delivery_status,
            NEW.delivery_notes,
            v_changed_by
        );
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.log_delivery_status_change() OWNER TO postgres;

--
-- TOC entry 710 (class 1255 OID 38227)
-- Name: prevent_order_item_deletion_after_progression(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.prevent_order_item_deletion_after_progression() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_status VARCHAR(50);
    v_remaining_items INTEGER;
BEGIN
    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = OLD.order_id
    FOR UPDATE;

    SELECT COUNT(*)
    INTO v_remaining_items
    FROM sales.order_items
    WHERE order_id = OLD.order_id
      AND order_item_id <> OLD.order_item_id;

    IF v_order_status IN (
        'Confirmed',
        'Awaiting Payment',
        'Ready for Production',
        'In Production',
        'Completed'
    )
    AND v_remaining_items = 0
    THEN
        RAISE EXCEPTION
            'Cannot delete the final item from order % while its status is %.',
            OLD.order_id,
            v_order_status;
    END IF;

    RETURN OLD;
END;
$$;


ALTER FUNCTION sales.prevent_order_item_deletion_after_progression() OWNER TO postgres;

--
-- TOC entry 711 (class 1255 OID 38231)
-- Name: protect_approved_modification_request(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.protect_approved_modification_request() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF OLD.approval_status IN ('Approved', 'Rejected', 'Cancelled')
       AND (
           NEW.order_id IS DISTINCT FROM OLD.order_id
           OR NEW.requested_by_customer IS DISTINCT FROM OLD.requested_by_customer
           OR NEW.modification_description IS DISTINCT FROM OLD.modification_description
           OR NEW.additional_amount IS DISTINCT FROM OLD.additional_amount
           OR NEW.requested_by_employee IS DISTINCT FROM OLD.requested_by_employee
           OR NEW.approved_fields IS DISTINCT FROM OLD.approved_fields
           OR NEW.reviewed_by IS DISTINCT FROM OLD.reviewed_by
           OR NEW.review_date IS DISTINCT FROM OLD.review_date
           OR NEW.review_comments IS DISTINCT FROM OLD.review_comments
       )
    THEN
        RAISE EXCEPTION
            'The contents and approval details of a reviewed modification request cannot be changed.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.protect_approved_modification_request() OWNER TO postgres;

--
-- TOC entry 713 (class 1255 OID 38246)
-- Name: protect_progressed_order_item_updates(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.protect_progressed_order_item_updates() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_order_status TEXT;
BEGIN
    SELECT order_status
    INTO v_order_status
    FROM sales.customer_orders
    WHERE order_id = OLD.order_id
    FOR UPDATE;

    IF v_order_status NOT IN ('Pending', 'Under Review', 'Cancelled')
       AND current_setting(
           'freesia.order_modification_authorized',
           TRUE
       ) IS DISTINCT FROM 'authorized'
    THEN
        RAISE EXCEPTION
            'Direct modification of order items is prohibited for order % in status %. Use an approved modification request.',
            OLD.order_id, v_order_status;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.protect_progressed_order_item_updates() OWNER TO postgres;

--
-- TOC entry 714 (class 1255 OID 38262)
-- Name: validate_delivery_workflow(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.validate_delivery_workflow() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_authorised_active BOOLEAN;
    v_verifier_active BOOLEAN;
BEGIN
    -- New deliveries must begin as Pending.
    IF TG_OP = 'INSERT' THEN
        IF NEW.delivery_status <> 'Pending' THEN
            RAISE EXCEPTION
                'New delivery records must begin with Pending status.';
        END IF;

        IF NEW.verified_by IS NOT NULL
           OR NEW.actual_delivery_date IS NOT NULL THEN
            RAISE EXCEPTION
                'New deliveries cannot contain completed delivery verification.';
        END IF;

        RETURN NEW;
    END IF;

    -- Protect completed and returned delivery records.
    IF OLD.delivery_status IN ('Delivered', 'Returned') THEN
        IF ROW(
            NEW.order_id,
            NEW.carrier_name,
            NEW.carrier_reference,
            NEW.dispatch_date,
            NEW.expected_delivery_date,
            NEW.actual_delivery_date,
            NEW.delivery_status,
            NEW.authorised_by,
            NEW.verified_by,
            NEW.carrier_confirmation,
            NEW.customer_confirmation,
            NEW.delivery_notes
        ) IS DISTINCT FROM ROW(
            OLD.order_id,
            OLD.carrier_name,
            OLD.carrier_reference,
            OLD.dispatch_date,
            OLD.expected_delivery_date,
            OLD.actual_delivery_date,
            OLD.delivery_status,
            OLD.authorised_by,
            OLD.verified_by,
            OLD.carrier_confirmation,
            OLD.customer_confirmation,
            OLD.delivery_notes
        ) THEN
            RAISE EXCEPTION
                'Completed delivery records cannot be operationally modified.';
        END IF;

        RETURN NEW;
    END IF;

    -- Dispatch authorisation cannot be changed once assigned.
    IF OLD.authorised_by IS NOT NULL
       AND NEW.authorised_by IS DISTINCT FROM OLD.authorised_by THEN
        RAISE EXCEPTION
            'Dispatch authorisation cannot be changed once assigned.';
    END IF;

    -- Verification cannot be assigned before delivery completion.
    IF NEW.verified_by IS DISTINCT FROM OLD.verified_by
       AND NEW.delivery_status <> 'Delivered' THEN
        RAISE EXCEPTION
            'Delivery verification can only be assigned when delivery is completed.';
    END IF;

    -- Enforce permitted status transitions.
    IF NEW.delivery_status IS DISTINCT FROM OLD.delivery_status THEN
        IF NOT (
            (OLD.delivery_status = 'Pending'
                AND NEW.delivery_status IN ('Ready for Dispatch', 'Failed'))
            OR
            (OLD.delivery_status = 'Ready for Dispatch'
                AND NEW.delivery_status IN ('Dispatched', 'Failed'))
            OR
            (OLD.delivery_status = 'Dispatched'
                AND NEW.delivery_status IN ('In Transit', 'Delivered', 'Failed'))
            OR
            (OLD.delivery_status = 'In Transit'
                AND NEW.delivery_status IN ('Delivered', 'Failed'))
            OR
            (OLD.delivery_status = 'Failed'
                AND NEW.delivery_status IN ('Redelivery Required', 'Returned'))
            OR
            (OLD.delivery_status = 'Redelivery Required'
                AND NEW.delivery_status IN ('Ready for Dispatch', 'Returned'))
        ) THEN
            RAISE EXCEPTION
                'Invalid delivery status transition: % to %.',
                OLD.delivery_status,
                NEW.delivery_status;
        END IF;
    END IF;

    -- All dispatch and subsequent delivery stages require
    -- an active authoriser.
    IF NEW.delivery_status IN (
        'Ready for Dispatch',
        'Dispatched',
        'In Transit',
        'Delivered'
    ) THEN
        SELECT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.authorised_by
              AND employment_status = 'Active'
        )
        INTO v_authorised_active;

        IF NOT v_authorised_active THEN
            RAISE EXCEPTION
                'An active employee must authorise dispatch.';
        END IF;
    END IF;

    -- Dispatch must have a timestamp.
    IF NEW.delivery_status IN (
        'Dispatched',
        'In Transit',
        'Delivered'
    ) AND NEW.dispatch_date IS NULL THEN
        RAISE EXCEPTION
            'A dispatch timestamp is required for this delivery status.';
    END IF;

    -- Validate completed delivery.
    IF NEW.delivery_status = 'Delivered' THEN

        IF NEW.carrier_confirmation IS DISTINCT FROM TRUE
           OR NEW.customer_confirmation IS DISTINCT FROM TRUE
           OR NEW.actual_delivery_date IS NULL
           OR NEW.verified_by IS NULL THEN
            RAISE EXCEPTION
                'Delivery requires both confirmations, an actual delivery date and an independent verifier.';
        END IF;

        IF NEW.verified_by = NEW.authorised_by THEN
            RAISE EXCEPTION
                'The delivery verifier must be different from the dispatch authoriser.';
        END IF;

        SELECT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.verified_by
              AND employment_status = 'Active'
        )
        INTO v_verifier_active;

        IF NOT v_verifier_active THEN
            RAISE EXCEPTION
                'The delivery verifier must be an active employee.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.validate_delivery_workflow() OWNER TO postgres;

--
-- TOC entry 629 (class 1255 OID 37227)
-- Name: validate_order_item_mapping(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.validate_order_item_mapping() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.mapping_id IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM inventory.meal_inventory_mappings m
           WHERE m.mapping_id = NEW.mapping_id
             AND m.meal_id = NEW.meal_id
             AND m.is_active = TRUE
       )
    THEN
        RAISE EXCEPTION
            'Selected inventory mapping is inactive or does not belong to this meal.';
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.validate_order_item_mapping() OWNER TO postgres;

--
-- TOC entry 709 (class 1255 OID 38225)
-- Name: validate_order_items_before_progression(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.validate_order_items_before_progression() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.order_status IN (
        'Confirmed',
        'Awaiting Payment',
        'Ready for Production',
        'In Production',
        'Completed'
    )
    AND OLD.order_status IS DISTINCT FROM NEW.order_status
    AND NOT EXISTS (
        SELECT 1
        FROM sales.order_items oi
        WHERE oi.order_id = NEW.order_id
    )
    THEN
        RAISE EXCEPTION
            'Order % cannot move to % because it has no order items.',
            NEW.order_reference,
            NEW.order_status;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.validate_order_items_before_progression() OWNER TO postgres;

--
-- TOC entry 717 (class 1255 OID 38229)
-- Name: validate_order_modification_approval(); Type: FUNCTION; Schema: sales; Owner: postgres
--

CREATE FUNCTION sales.validate_order_modification_approval() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_field TEXT;
    v_allowed_fields TEXT[] := ARRAY[
        'meal_id',
        'quantity',
        'portion_description',
        'unit_price',
        'special_instructions',
        'mapping_id'
    ];
BEGIN
    IF NEW.approval_status = 'Approved' THEN

        IF NEW.approved_fields IS NULL
           OR jsonb_typeof(NEW.approved_fields) <> 'array'
           OR NEW.approved_fields = '[]'::jsonb
        THEN
            RAISE EXCEPTION
                'An approved request must specify its approved fields.';
        END IF;

        FOR v_field IN
            SELECT jsonb_array_elements_text(NEW.approved_fields)
        LOOP
            IF NOT v_field = ANY(v_allowed_fields) THEN
                RAISE EXCEPTION
                    'Field "%" cannot be approved for modification.',
                    v_field;
            END IF;
        END LOOP;

        IF NEW.reviewed_by IS NULL
           OR NEW.reviewed_by = NEW.requested_by_employee
        THEN
            RAISE EXCEPTION
                'An independent reviewer is required.';
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM core.employees
            WHERE employee_id = NEW.reviewed_by
              AND employment_status = 'Active'
        ) THEN
            RAISE EXCEPTION
                'The reviewer must be an active employee.';
        END IF;

        IF NEW.review_date IS NULL THEN
            NEW.review_date := CURRENT_TIMESTAMP;
        END IF;
    END IF;

    IF NEW.approval_status = 'Rejected'
       AND NEW.reviewed_by IS NULL
    THEN
        RAISE EXCEPTION
            'A reviewer is required for rejection.';
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF OLD.approval_status IN ('Approved', 'Rejected', 'Cancelled')
           AND NEW.approval_status <> OLD.approval_status
        THEN
            RAISE EXCEPTION
                'A reviewed or cancelled request cannot be reopened or reclassified.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;


ALTER FUNCTION sales.validate_order_modification_approval() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 224 (class 1259 OID 32779)
-- Name: departments; Type: TABLE; Schema: core; Owner: postgres
--

CREATE TABLE core.departments (
    department_id integer NOT NULL,
    department_name character varying(100) NOT NULL,
    department_code character varying(20) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    manager_employee_id integer,
    CONSTRAINT chk_department_name CHECK ((length(TRIM(BOTH FROM department_name)) > 0))
);


ALTER TABLE core.departments OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 32778)
-- Name: departments_department_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.departments ALTER COLUMN department_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.departments_department_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 228 (class 1259 OID 32807)
-- Name: employees; Type: TABLE; Schema: core; Owner: postgres
--

CREATE TABLE core.employees (
    employee_id integer NOT NULL,
    first_name character varying(50) NOT NULL,
    last_name character varying(50) NOT NULL,
    department_id integer,
    organizational_unit_id integer,
    job_title character varying(100) NOT NULL,
    phone_number character varying(20),
    email character varying(100),
    address text,
    employment_date date NOT NULL,
    employment_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reports_to_employee_id integer,
    CONSTRAINT chk_employee_assignment CHECK ((((department_id IS NOT NULL) AND (organizational_unit_id IS NULL)) OR ((department_id IS NULL) AND (organizational_unit_id IS NOT NULL)))),
    CONSTRAINT chk_employment_status CHECK (((employment_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Resigned'::character varying, 'Terminated'::character varying])::text[])))
);


ALTER TABLE core.employees OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 32806)
-- Name: employees_employee_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.employees ALTER COLUMN employee_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.employees_employee_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 226 (class 1259 OID 32793)
-- Name: organizational_units; Type: TABLE; Schema: core; Owner: postgres
--

CREATE TABLE core.organizational_units (
    organizational_unit_id integer NOT NULL,
    unit_name character varying(100) NOT NULL,
    unit_code character varying(20) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_unit_name CHECK ((length(TRIM(BOTH FROM unit_name)) > 0))
);


ALTER TABLE core.organizational_units OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 32792)
-- Name: organizational_units_organizational_unit_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.organizational_units ALTER COLUMN organizational_unit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.organizational_units_organizational_unit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 534 (class 1259 OID 37129)
-- Name: system_roles; Type: TABLE; Schema: core; Owner: postgres
--

CREATE TABLE core.system_roles (
    role_id integer NOT NULL,
    role_name character varying(80) NOT NULL,
    role_description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE core.system_roles OWNER TO postgres;

--
-- TOC entry 533 (class 1259 OID 37128)
-- Name: system_roles_role_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.system_roles ALTER COLUMN role_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.system_roles_role_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 536 (class 1259 OID 37141)
-- Name: user_accounts; Type: TABLE; Schema: core; Owner: postgres
--

CREATE TABLE core.user_accounts (
    user_id integer NOT NULL,
    employee_id integer NOT NULL,
    username character varying(80) NOT NULL,
    password_hash text NOT NULL,
    role_id integer NOT NULL,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    last_login timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT user_accounts_account_status_check CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Locked'::character varying, 'Disabled'::character varying])::text[])))
);


ALTER TABLE core.user_accounts OWNER TO postgres;

--
-- TOC entry 535 (class 1259 OID 37140)
-- Name: user_accounts_user_id_seq; Type: SEQUENCE; Schema: core; Owner: postgres
--

ALTER TABLE core.user_accounts ALTER COLUMN user_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME core.user_accounts_user_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 612 (class 1259 OID 38046)
-- Name: approval_authorities; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.approval_authorities (
    authority_id integer NOT NULL,
    employee_id integer NOT NULL,
    approval_stage character varying(30) NOT NULL,
    authorized_from date DEFAULT CURRENT_DATE NOT NULL,
    authorized_until date,
    granted_by integer NOT NULL,
    authorization_reference character varying(100),
    authority_notes text NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    period_closure_id integer,
    CONSTRAINT approval_authorities_approval_stage_check CHECK (((approval_stage)::text = ANY ((ARRAY['Financial Review'::character varying, 'Management Approval'::character varying, 'Final Closure'::character varying])::text[]))),
    CONSTRAINT chk_authority_dates CHECK (((authorized_until IS NULL) OR (authorized_until >= authorized_from))),
    CONSTRAINT chk_authority_notes CHECK ((length(TRIM(BOTH FROM authority_notes)) > 0))
);


ALTER TABLE finance.approval_authorities OWNER TO postgres;

--
-- TOC entry 611 (class 1259 OID 38045)
-- Name: approval_authorities_authority_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.approval_authorities_authority_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.approval_authorities_authority_id_seq OWNER TO postgres;

--
-- TOC entry 8483 (class 0 OID 0)
-- Dependencies: 611
-- Name: approval_authorities_authority_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.approval_authorities_authority_id_seq OWNED BY finance.approval_authorities.authority_id;


--
-- TOC entry 362 (class 1259 OID 34644)
-- Name: bank_reconciliation_adjustments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_reconciliation_adjustments (
    adjustment_id integer NOT NULL,
    bank_reconciliation_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    adjustment_type character varying(40) NOT NULL,
    adjustment_description text NOT NULL,
    adjustment_amount numeric(14,2) NOT NULL,
    adjustment_direction character varying(10) NOT NULL,
    adjustment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    recorded_by integer NOT NULL,
    approved_by integer,
    adjustment_date date NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_adjustment_amount CHECK ((adjustment_amount > (0)::numeric)),
    CONSTRAINT chk_bank_adjustment_description CHECK ((length(TRIM(BOTH FROM adjustment_description)) > 0)),
    CONSTRAINT chk_bank_adjustment_direction CHECK (((adjustment_direction)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[]))),
    CONSTRAINT chk_bank_adjustment_status CHECK (((adjustment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Posted'::character varying])::text[]))),
    CONSTRAINT chk_bank_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Bank Charges'::character varying, 'Bank Interest'::character varying, 'Direct Debit'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.bank_reconciliation_adjustments OWNER TO postgres;

--
-- TOC entry 361 (class 1259 OID 34643)
-- Name: bank_reconciliation_adjustments_adjustment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.bank_reconciliation_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_reconciliation_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 575 (class 1259 OID 37605)
-- Name: bank_reconciliation_exceptions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_reconciliation_exceptions (
    exception_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    exception_reference character varying(50) NOT NULL,
    exception_type character varying(40) NOT NULL,
    exception_description text NOT NULL,
    assigned_to integer,
    investigation_status character varying(25) DEFAULT 'Open'::character varying NOT NULL,
    investigation_notes text,
    resolution_action text,
    resolved_by integer,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    related_bank_transaction_id integer,
    CONSTRAINT chk_bank_exception_status CHECK (((investigation_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Escalated'::character varying])::text[]))),
    CONSTRAINT chk_bank_exception_type CHECK (((exception_type)::text = ANY ((ARRAY['Reversed Payment'::character varying, 'Amount Mismatch'::character varying, 'Missing ERP Payment'::character varying, 'Duplicate Bank Transaction'::character varying, 'Unidentified Transaction'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.bank_reconciliation_exceptions OWNER TO postgres;

--
-- TOC entry 574 (class 1259 OID 37604)
-- Name: bank_reconciliation_exceptions_exception_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_reconciliation_exceptions_exception_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_reconciliation_exceptions_exception_id_seq OWNER TO postgres;

--
-- TOC entry 8486 (class 0 OID 0)
-- Dependencies: 574
-- Name: bank_reconciliation_exceptions_exception_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_reconciliation_exceptions_exception_id_seq OWNED BY finance.bank_reconciliation_exceptions.exception_id;


--
-- TOC entry 594 (class 1259 OID 37848)
-- Name: bank_reconciliation_match_history; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_reconciliation_match_history (
    match_history_id integer NOT NULL,
    original_match_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    matched_amount numeric(14,2) NOT NULL,
    matching_status character varying(20) NOT NULL,
    originally_matched_by integer NOT NULL,
    originally_matched_at timestamp with time zone NOT NULL,
    matching_notes text,
    history_action character varying(30) NOT NULL,
    action_reason text NOT NULL,
    action_by integer NOT NULL,
    action_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_match_history_action CHECK (((history_action)::text = ANY ((ARRAY['Released for Correction'::character varying, 'Superseded by Rematching'::character varying])::text[])))
);


ALTER TABLE finance.bank_reconciliation_match_history OWNER TO postgres;

--
-- TOC entry 593 (class 1259 OID 37847)
-- Name: bank_reconciliation_match_history_match_history_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_reconciliation_match_history_match_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_reconciliation_match_history_match_history_id_seq OWNER TO postgres;

--
-- TOC entry 8488 (class 0 OID 0)
-- Dependencies: 593
-- Name: bank_reconciliation_match_history_match_history_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_reconciliation_match_history_match_history_id_seq OWNED BY finance.bank_reconciliation_match_history.match_history_id;


--
-- TOC entry 578 (class 1259 OID 37650)
-- Name: bank_reconciliation_matches; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_reconciliation_matches (
    reconciliation_match_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    matched_amount numeric(14,2) NOT NULL,
    matching_status character varying(20) DEFAULT 'Matched'::character varying NOT NULL,
    matched_by integer NOT NULL,
    matched_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    matching_notes text,
    CONSTRAINT chk_reconciliation_match_amount CHECK ((matched_amount > (0)::numeric)),
    CONSTRAINT chk_reconciliation_match_status CHECK (((matching_status)::text = ANY ((ARRAY['Matched'::character varying, 'Discrepancy'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE finance.bank_reconciliation_matches OWNER TO postgres;

--
-- TOC entry 577 (class 1259 OID 37649)
-- Name: bank_reconciliation_matches_reconciliation_match_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_reconciliation_matches_reconciliation_match_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_reconciliation_matches_reconciliation_match_id_seq OWNER TO postgres;

--
-- TOC entry 8490 (class 0 OID 0)
-- Dependencies: 577
-- Name: bank_reconciliation_matches_reconciliation_match_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_reconciliation_matches_reconciliation_match_id_seq OWNED BY finance.bank_reconciliation_matches.reconciliation_match_id;


--
-- TOC entry 360 (class 1259 OID 34614)
-- Name: bank_reconciliations; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_reconciliations (
    bank_reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    bank_statement_id integer NOT NULL,
    reconciliation_date date NOT NULL,
    statement_closing_balance numeric(14,2) NOT NULL,
    erp_closing_balance numeric(14,2) NOT NULL,
    balance_difference numeric(14,2) GENERATED ALWAYS AS ((statement_closing_balance - erp_closing_balance)) STORED,
    performed_by integer NOT NULL,
    reviewed_by integer,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    review_date timestamp with time zone,
    reconciliation_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_reconciliation_balances CHECK (((statement_closing_balance >= (0)::numeric) AND (erp_closing_balance >= (0)::numeric))),
    CONSTRAINT chk_bank_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Reconciled'::character varying, 'Discrepancy'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.bank_reconciliations OWNER TO postgres;

--
-- TOC entry 359 (class 1259 OID 34613)
-- Name: bank_reconciliations_bank_reconciliation_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.bank_reconciliations ALTER COLUMN bank_reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_reconciliations_bank_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 588 (class 1259 OID 37788)
-- Name: bank_statement_closure_cycles; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statement_closure_cycles (
    closure_cycle_id integer NOT NULL,
    closure_id integer NOT NULL,
    cycle_number integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    total_transactions integer NOT NULL,
    matched_transactions integer NOT NULL,
    discrepancy_transactions integer NOT NULL,
    unmatched_transactions integer NOT NULL,
    total_debits numeric(14,2) NOT NULL,
    total_credits numeric(14,2) NOT NULL,
    net_bank_movement numeric(14,2) NOT NULL,
    closed_by integer NOT NULL,
    closure_notes text,
    closed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_closure_cycle_number CHECK ((cycle_number > 1)),
    CONSTRAINT chk_closure_cycle_reconciled CHECK (((total_transactions = matched_transactions) AND (discrepancy_transactions = 0) AND (unmatched_transactions = 0)))
);


ALTER TABLE finance.bank_statement_closure_cycles OWNER TO postgres;

--
-- TOC entry 587 (class 1259 OID 37787)
-- Name: bank_statement_closure_cycles_closure_cycle_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_statement_closure_cycles_closure_cycle_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_statement_closure_cycles_closure_cycle_id_seq OWNER TO postgres;

--
-- TOC entry 8493 (class 0 OID 0)
-- Dependencies: 587
-- Name: bank_statement_closure_cycles_closure_cycle_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_statement_closure_cycles_closure_cycle_id_seq OWNED BY finance.bank_statement_closure_cycles.closure_cycle_id;


--
-- TOC entry 582 (class 1259 OID 37693)
-- Name: bank_statement_closures; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statement_closures (
    closure_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    bank_account_reference character varying(50) NOT NULL,
    closure_status character varying(20) DEFAULT 'Closed'::character varying NOT NULL,
    total_transactions integer NOT NULL,
    matched_transactions integer NOT NULL,
    discrepancy_transactions integer NOT NULL,
    unmatched_transactions integer NOT NULL,
    total_debits numeric(14,2) NOT NULL,
    total_credits numeric(14,2) NOT NULL,
    net_bank_movement numeric(14,2) NOT NULL,
    closed_by integer NOT NULL,
    closure_notes text,
    closed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_closure_counts CHECK (((total_transactions >= 0) AND (matched_transactions >= 0) AND (discrepancy_transactions >= 0) AND (unmatched_transactions >= 0))),
    CONSTRAINT chk_statement_closure_status CHECK (((closure_status)::text = ANY ((ARRAY['Closed'::character varying, 'Reopened'::character varying])::text[])))
);


ALTER TABLE finance.bank_statement_closures OWNER TO postgres;

--
-- TOC entry 581 (class 1259 OID 37692)
-- Name: bank_statement_closures_closure_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_statement_closures_closure_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_statement_closures_closure_id_seq OWNER TO postgres;

--
-- TOC entry 8495 (class 0 OID 0)
-- Dependencies: 581
-- Name: bank_statement_closures_closure_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_statement_closures_closure_id_seq OWNED BY finance.bank_statement_closures.closure_id;


--
-- TOC entry 358 (class 1259 OID 34588)
-- Name: bank_statement_lines; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statement_lines (
    statement_line_id integer NOT NULL,
    bank_statement_id integer NOT NULL,
    transaction_date date NOT NULL,
    bank_reference character varying(150),
    transaction_description text NOT NULL,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    statement_balance numeric(14,2),
    matched_bank_transaction_id integer,
    matching_status character varying(20) DEFAULT 'Unmatched'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_line_amounts CHECK ((((debit_amount > (0)::numeric) AND (credit_amount = (0)::numeric)) OR ((credit_amount > (0)::numeric) AND (debit_amount = (0)::numeric)))),
    CONSTRAINT chk_statement_line_balance CHECK (((statement_balance IS NULL) OR (statement_balance >= (0)::numeric))),
    CONSTRAINT chk_statement_line_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_statement_line_matching_status CHECK (((matching_status)::text = ANY ((ARRAY['Unmatched'::character varying, 'Matched'::character varying, 'Missing in ERP'::character varying, 'Duplicate'::character varying, 'Under Investigation'::character varying])::text[])))
);


ALTER TABLE finance.bank_statement_lines OWNER TO postgres;

--
-- TOC entry 357 (class 1259 OID 34587)
-- Name: bank_statement_lines_statement_line_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.bank_statement_lines ALTER COLUMN statement_line_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_statement_lines_statement_line_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 584 (class 1259 OID 37717)
-- Name: bank_statement_reopenings; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statement_reopenings (
    reopening_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    reopening_reason text NOT NULL,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_notes text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approved_at timestamp with time zone,
    CONSTRAINT chk_bank_statement_reopening_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.bank_statement_reopenings OWNER TO postgres;

--
-- TOC entry 583 (class 1259 OID 37716)
-- Name: bank_statement_reopenings_reopening_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_statement_reopenings_reopening_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_statement_reopenings_reopening_id_seq OWNER TO postgres;

--
-- TOC entry 8498 (class 0 OID 0)
-- Dependencies: 583
-- Name: bank_statement_reopenings_reopening_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_statement_reopenings_reopening_id_seq OWNED BY finance.bank_statement_reopenings.reopening_id;


--
-- TOC entry 571 (class 1259 OID 37579)
-- Name: bank_statement_transactions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statement_transactions (
    bank_transaction_id integer NOT NULL,
    bank_account_reference character varying(50) NOT NULL,
    statement_reference character varying(100) NOT NULL,
    transaction_reference character varying(100),
    transaction_date date NOT NULL,
    transaction_description text,
    transaction_type character varying(20) NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    reconciliation_status character varying(20) DEFAULT 'Unmatched'::character varying NOT NULL,
    imported_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Unmatched'::character varying, 'Matched'::character varying, 'Discrepancy'::character varying, 'Excluded'::character varying])::text[]))),
    CONSTRAINT chk_bank_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_bank_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[])))
);


ALTER TABLE finance.bank_statement_transactions OWNER TO postgres;

--
-- TOC entry 570 (class 1259 OID 37578)
-- Name: bank_statement_transactions_bank_transaction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_statement_transactions_bank_transaction_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_statement_transactions_bank_transaction_id_seq OWNER TO postgres;

--
-- TOC entry 8500 (class 0 OID 0)
-- Dependencies: 570
-- Name: bank_statement_transactions_bank_transaction_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_statement_transactions_bank_transaction_id_seq OWNED BY finance.bank_statement_transactions.bank_transaction_id;


--
-- TOC entry 356 (class 1259 OID 34564)
-- Name: bank_statements; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_statements (
    bank_statement_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    statement_reference character varying(100) NOT NULL,
    statement_start_date date NOT NULL,
    statement_end_date date NOT NULL,
    opening_balance numeric(14,2) NOT NULL,
    closing_balance numeric(14,2) NOT NULL,
    uploaded_file_location text,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    statement_status character varying(20) DEFAULT 'Uploaded'::character varying NOT NULL,
    CONSTRAINT chk_bank_statement_dates CHECK ((statement_end_date >= statement_start_date)),
    CONSTRAINT chk_bank_statement_status CHECK (((statement_status)::text = ANY ((ARRAY['Uploaded'::character varying, 'Under Review'::character varying, 'Reconciled'::character varying, 'Discrepancy'::character varying])::text[])))
);


ALTER TABLE finance.bank_statements OWNER TO postgres;

--
-- TOC entry 355 (class 1259 OID 34563)
-- Name: bank_statements_bank_statement_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.bank_statements ALTER COLUMN bank_statement_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_statements_bank_statement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 586 (class 1259 OID 37750)
-- Name: bank_transaction_corrections; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_transaction_corrections (
    correction_id integer NOT NULL,
    bank_transaction_id integer NOT NULL,
    correction_reference character varying(100) NOT NULL,
    correction_reason text NOT NULL,
    original_transaction_reference character varying(100),
    proposed_transaction_reference character varying(100),
    original_transaction_date date,
    proposed_transaction_date date,
    original_transaction_amount numeric(14,2),
    proposed_transaction_amount numeric(14,2),
    original_transaction_description text,
    proposed_transaction_description text,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_notes text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approved_at timestamp with time zone,
    CONSTRAINT chk_bank_correction_amounts CHECK ((((original_transaction_amount IS NULL) OR (original_transaction_amount > (0)::numeric)) AND ((proposed_transaction_amount IS NULL) OR (proposed_transaction_amount > (0)::numeric)))),
    CONSTRAINT chk_bank_correction_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.bank_transaction_corrections OWNER TO postgres;

--
-- TOC entry 585 (class 1259 OID 37749)
-- Name: bank_transaction_corrections_correction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.bank_transaction_corrections_correction_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.bank_transaction_corrections_correction_id_seq OWNER TO postgres;

--
-- TOC entry 8503 (class 0 OID 0)
-- Dependencies: 585
-- Name: bank_transaction_corrections_correction_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.bank_transaction_corrections_correction_id_seq OWNED BY finance.bank_transaction_corrections.correction_id;


--
-- TOC entry 318 (class 1259 OID 33966)
-- Name: bank_transactions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.bank_transactions (
    bank_transaction_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    transaction_reference character varying(100) NOT NULL,
    transaction_date date NOT NULL,
    transaction_type character varying(20) NOT NULL,
    transaction_description text NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    source_type character varying(40),
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_bank_transaction_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_bank_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Credit'::character varying, 'Debit'::character varying])::text[])))
);


ALTER TABLE finance.bank_transactions OWNER TO postgres;

--
-- TOC entry 317 (class 1259 OID 33965)
-- Name: bank_transactions_bank_transaction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.bank_transactions ALTER COLUMN bank_transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.bank_transactions_bank_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 324 (class 1259 OID 34051)
-- Name: cash_deposits; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.cash_deposits (
    cash_deposit_id integer NOT NULL,
    deposit_reference character varying(50) NOT NULL,
    reconciliation_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    deposit_amount numeric(14,2) NOT NULL,
    deposit_date date NOT NULL,
    bank_transaction_id integer,
    deposited_by integer NOT NULL,
    verified_by integer,
    deposit_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    deposit_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_deposit_amount CHECK ((deposit_amount > (0)::numeric)),
    CONSTRAINT chk_cash_deposit_status CHECK (((deposit_status)::text = ANY ((ARRAY['Pending'::character varying, 'Deposited'::character varying, 'Verified'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.cash_deposits OWNER TO postgres;

--
-- TOC entry 323 (class 1259 OID 34050)
-- Name: cash_deposits_cash_deposit_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.cash_deposits ALTER COLUMN cash_deposit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_deposits_cash_deposit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 322 (class 1259 OID 34020)
-- Name: cash_reconciliation_adjustments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.cash_reconciliation_adjustments (
    adjustment_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    adjustment_type character varying(30) NOT NULL,
    adjustment_amount numeric(14,2) NOT NULL,
    adjustment_reason text NOT NULL,
    investigated_by integer NOT NULL,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_adjustment_amount CHECK ((adjustment_amount > (0)::numeric)),
    CONSTRAINT chk_cash_adjustment_reason CHECK ((length(TRIM(BOTH FROM adjustment_reason)) > 0)),
    CONSTRAINT chk_cash_adjustment_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_cash_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Cash Shortage'::character varying, 'Cash Surplus'::character varying, 'Correction'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.cash_reconciliation_adjustments OWNER TO postgres;

--
-- TOC entry 321 (class 1259 OID 34019)
-- Name: cash_reconciliation_adjustments_adjustment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.cash_reconciliation_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_reconciliation_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 320 (class 1259 OID 33991)
-- Name: cash_reconciliations; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.cash_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    reconciliation_date date NOT NULL,
    system_cash_balance numeric(14,2) NOT NULL,
    physical_cash_count numeric(14,2) NOT NULL,
    variance_amount numeric(14,2) GENERATED ALWAYS AS ((physical_cash_count - system_cash_balance)) STORED,
    counted_by integer NOT NULL,
    verified_by integer,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verification_date timestamp with time zone,
    reconciliation_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cash_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Discrepancy'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_cash_system_balance CHECK ((system_cash_balance >= (0)::numeric)),
    CONSTRAINT chk_physical_cash CHECK ((physical_cash_count >= (0)::numeric))
);


ALTER TABLE finance.cash_reconciliations OWNER TO postgres;

--
-- TOC entry 319 (class 1259 OID 33990)
-- Name: cash_reconciliations_reconciliation_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.cash_reconciliations ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.cash_reconciliations_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 346 (class 1259 OID 34406)
-- Name: chart_of_accounts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.chart_of_accounts (
    account_id integer NOT NULL,
    account_code character varying(20) NOT NULL,
    account_name character varying(150) NOT NULL,
    account_type character varying(20) NOT NULL,
    parent_account_id integer,
    account_description text,
    is_control_account boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_account_code CHECK ((length(TRIM(BOTH FROM account_code)) > 0)),
    CONSTRAINT chk_account_name CHECK ((length(TRIM(BOTH FROM account_name)) > 0)),
    CONSTRAINT chk_account_not_own_parent CHECK (((parent_account_id IS NULL) OR (parent_account_id <> account_id))),
    CONSTRAINT chk_account_type CHECK (((account_type)::text = ANY ((ARRAY['Asset'::character varying, 'Liability'::character varying, 'Equity'::character varying, 'Income'::character varying, 'Expense'::character varying])::text[])))
);


ALTER TABLE finance.chart_of_accounts OWNER TO postgres;

--
-- TOC entry 345 (class 1259 OID 34405)
-- Name: chart_of_accounts_account_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.chart_of_accounts ALTER COLUMN account_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.chart_of_accounts_account_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 316 (class 1259 OID 33951)
-- Name: company_bank_accounts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.company_bank_accounts (
    bank_account_id integer NOT NULL,
    bank_name character varying(150) NOT NULL,
    account_name character varying(150) NOT NULL,
    account_number character varying(50) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    opening_balance_date date,
    account_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_bank_account_number CHECK ((length(TRIM(BOTH FROM account_number)) > 0)),
    CONSTRAINT chk_bank_account_status CHECK (((account_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_bank_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_bank_opening_balance CHECK ((opening_balance >= (0)::numeric))
);


ALTER TABLE finance.company_bank_accounts OWNER TO postgres;

--
-- TOC entry 315 (class 1259 OID 33950)
-- Name: company_bank_accounts_bank_account_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.company_bank_accounts ALTER COLUMN bank_account_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.company_bank_accounts_bank_account_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 342 (class 1259 OID 34359)
-- Name: currencies; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.currencies (
    currency_id integer NOT NULL,
    currency_code character varying(3) NOT NULL,
    currency_name character varying(100) NOT NULL,
    currency_symbol character varying(10),
    is_base_currency boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_currency_code CHECK (((length(TRIM(BOTH FROM currency_code)) = 3) AND ((currency_code)::text = upper((currency_code)::text)))),
    CONSTRAINT chk_currency_name CHECK ((length(TRIM(BOTH FROM currency_name)) > 0))
);


ALTER TABLE finance.currencies OWNER TO postgres;

--
-- TOC entry 341 (class 1259 OID 34358)
-- Name: currencies_currency_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.currencies ALTER COLUMN currency_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.currencies_currency_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 314 (class 1259 OID 33926)
-- Name: customer_account_statements; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_account_statements (
    statement_id integer NOT NULL,
    statement_reference character varying(50) NOT NULL,
    customer_id integer NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    total_invoices numeric(14,2) DEFAULT 0 NOT NULL,
    total_payments numeric(14,2) DEFAULT 0 NOT NULL,
    total_refunds numeric(14,2) DEFAULT 0 NOT NULL,
    closing_balance numeric(14,2) DEFAULT 0 NOT NULL,
    generated_by integer NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_statement_period CHECK ((period_end >= period_start))
);


ALTER TABLE finance.customer_account_statements OWNER TO postgres;

--
-- TOC entry 313 (class 1259 OID 33925)
-- Name: customer_account_statements_statement_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.customer_account_statements ALTER COLUMN statement_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_account_statements_statement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 304 (class 1259 OID 33755)
-- Name: customer_invoices; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_invoices (
    invoice_id integer NOT NULL,
    invoice_reference character varying(30) NOT NULL,
    order_id integer NOT NULL,
    customer_id integer NOT NULL,
    invoice_date date DEFAULT CURRENT_DATE NOT NULL,
    due_date date,
    invoice_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    invoice_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    verified_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_invoice_amount CHECK ((invoice_amount > (0)::numeric)),
    CONSTRAINT chk_invoice_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_invoice_due_date CHECK (((due_date IS NULL) OR (due_date >= invoice_date))),
    CONSTRAINT chk_invoice_status CHECK (((invoice_status)::text = ANY ((ARRAY['Draft'::character varying, 'Issued'::character varying, 'Partially Paid'::character varying, 'Paid'::character varying, 'Cancelled'::character varying, 'Overdue'::character varying])::text[])))
);


ALTER TABLE finance.customer_invoices OWNER TO postgres;

--
-- TOC entry 303 (class 1259 OID 33754)
-- Name: customer_invoices_invoice_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.customer_invoices ALTER COLUMN invoice_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_invoices_invoice_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 312 (class 1259 OID 33895)
-- Name: customer_payment_receipts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_payment_receipts (
    receipt_id integer NOT NULL,
    receipt_reference character varying(50) NOT NULL,
    payment_id integer NOT NULL,
    customer_id integer NOT NULL,
    receipt_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) NOT NULL,
    receipt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    issued_by integer NOT NULL,
    delivery_channel character varying(20) DEFAULT 'WhatsApp'::character varying NOT NULL,
    delivery_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    delivery_date timestamp with time zone,
    CONSTRAINT chk_receipt_amount CHECK ((receipt_amount > (0)::numeric)),
    CONSTRAINT chk_receipt_channel CHECK (((delivery_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Email'::character varying, 'Printed'::character varying])::text[]))),
    CONSTRAINT chk_receipt_delivery_status CHECK (((delivery_status)::text = ANY ((ARRAY['Pending'::character varying, 'Sent'::character varying, 'Delivered'::character varying, 'Failed'::character varying])::text[])))
);


ALTER TABLE finance.customer_payment_receipts OWNER TO postgres;

--
-- TOC entry 311 (class 1259 OID 33894)
-- Name: customer_payment_receipts_receipt_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.customer_payment_receipts ALTER COLUMN receipt_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_payment_receipts_receipt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 625 (class 1259 OID 38194)
-- Name: customer_payment_status_history; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_payment_status_history (
    history_id integer NOT NULL,
    payment_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    changed_by integer NOT NULL,
    change_reason text NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE finance.customer_payment_status_history OWNER TO postgres;

--
-- TOC entry 624 (class 1259 OID 38193)
-- Name: customer_payment_status_history_history_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.customer_payment_status_history_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.customer_payment_status_history_history_id_seq OWNER TO postgres;

--
-- TOC entry 8514 (class 0 OID 0)
-- Dependencies: 624
-- Name: customer_payment_status_history_history_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.customer_payment_status_history_history_id_seq OWNED BY finance.customer_payment_status_history.history_id;


--
-- TOC entry 306 (class 1259 OID 33791)
-- Name: customer_payments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_payments (
    payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    invoice_id integer NOT NULL,
    customer_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    payment_method character varying(30) NOT NULL,
    payment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    recorded_by integer NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_customer_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_customer_payment_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_customer_payment_method CHECK (((payment_method)::text = ANY ((ARRAY['Bank Transfer'::character varying, 'Cash'::character varying, 'POS/Card'::character varying])::text[]))),
    CONSTRAINT chk_customer_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE finance.customer_payments OWNER TO postgres;

--
-- TOC entry 305 (class 1259 OID 33790)
-- Name: customer_payments_payment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.customer_payments ALTER COLUMN payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_payments_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 310 (class 1259 OID 33850)
-- Name: customer_refunds; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.customer_refunds (
    refund_id integer NOT NULL,
    refund_reference character varying(50) NOT NULL,
    payment_id integer NOT NULL,
    invoice_id integer NOT NULL,
    customer_id integer NOT NULL,
    refund_amount numeric(14,2) NOT NULL,
    refund_reason text NOT NULL,
    refund_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_date timestamp with time zone,
    refund_date date,
    refund_notes text,
    CONSTRAINT chk_customer_refund_amount CHECK ((refund_amount > (0)::numeric)),
    CONSTRAINT chk_customer_refund_reason CHECK ((length(TRIM(BOTH FROM refund_reason)) > 0)),
    CONSTRAINT chk_customer_refund_status CHECK (((refund_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Processed'::character varying])::text[])))
);


ALTER TABLE finance.customer_refunds OWNER TO postgres;

--
-- TOC entry 309 (class 1259 OID 33849)
-- Name: customer_refunds_refund_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.customer_refunds ALTER COLUMN refund_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.customer_refunds_refund_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 344 (class 1259 OID 34372)
-- Name: exchange_rates; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.exchange_rates (
    exchange_rate_id integer NOT NULL,
    from_currency_id integer NOT NULL,
    to_currency_id integer NOT NULL,
    exchange_rate numeric(18,6) NOT NULL,
    effective_date date NOT NULL,
    expiry_date date,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    entered_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_exchange_rate_currencies CHECK ((from_currency_id <> to_currency_id)),
    CONSTRAINT chk_exchange_rate_dates CHECK (((expiry_date IS NULL) OR (expiry_date >= effective_date))),
    CONSTRAINT chk_exchange_rate_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_exchange_rate_value CHECK ((exchange_rate > (0)::numeric))
);


ALTER TABLE finance.exchange_rates OWNER TO postgres;

--
-- TOC entry 343 (class 1259 OID 34371)
-- Name: exchange_rates_exchange_rate_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.exchange_rates ALTER COLUMN exchange_rate_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.exchange_rates_exchange_rate_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 330 (class 1259 OID 34164)
-- Name: expense_documents; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.expense_documents (
    expense_document_id integer NOT NULL,
    expense_request_id integer NOT NULL,
    expense_payment_id integer,
    document_type character varying(40) NOT NULL,
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_expense_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_expense_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_expense_document_type CHECK (((document_type)::text = ANY ((ARRAY['Quotation'::character varying, 'Supplier Invoice'::character varying, 'Receipt'::character varying, 'Payment Evidence'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.expense_documents OWNER TO postgres;

--
-- TOC entry 329 (class 1259 OID 34163)
-- Name: expense_documents_expense_document_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.expense_documents ALTER COLUMN expense_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_documents_expense_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 328 (class 1259 OID 34125)
-- Name: expense_payments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.expense_payments (
    expense_payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    expense_request_id integer NOT NULL,
    bank_account_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    payment_date date NOT NULL,
    bank_transaction_id integer,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    processed_by integer NOT NULL,
    verified_by integer,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expense_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_expense_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Completed'::character varying, 'Failed'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE finance.expense_payments OWNER TO postgres;

--
-- TOC entry 327 (class 1259 OID 34124)
-- Name: expense_payments_expense_payment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.expense_payments ALTER COLUMN expense_payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_payments_expense_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 326 (class 1259 OID 34091)
-- Name: expense_requests; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.expense_requests (
    expense_request_id integer NOT NULL,
    expense_reference character varying(50) NOT NULL,
    department_id integer NOT NULL,
    requested_by integer NOT NULL,
    expense_category character varying(100) NOT NULL,
    expense_description text NOT NULL,
    requested_amount numeric(14,2) NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    required_date date,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expense_request_amount CHECK ((requested_amount > (0)::numeric)),
    CONSTRAINT chk_expense_request_category CHECK ((length(TRIM(BOTH FROM expense_category)) > 0)),
    CONSTRAINT chk_expense_request_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_expense_request_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0)),
    CONSTRAINT chk_expense_request_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE finance.expense_requests OWNER TO postgres;

--
-- TOC entry 325 (class 1259 OID 34090)
-- Name: expense_requests_expense_request_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.expense_requests ALTER COLUMN expense_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.expense_requests_expense_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 610 (class 1259 OID 38003)
-- Name: financial_period_approvals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_approvals (
    period_approval_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    approval_stage character varying(30) NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_notes text NOT NULL,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decided_at timestamp with time zone,
    CONSTRAINT chk_financial_period_approval_decision CHECK (((((approval_status)::text = 'Pending'::text) AND (approved_by IS NULL) AND (decided_at IS NULL)) OR (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying])::text[])) AND (approved_by IS NOT NULL) AND (decided_at IS NOT NULL)))),
    CONSTRAINT chk_financial_period_approval_notes CHECK ((btrim(approval_notes) <> ''::text)),
    CONSTRAINT chk_financial_period_approval_stage CHECK (((approval_stage)::text = ANY ((ARRAY['Financial Review'::character varying, 'Management Approval'::character varying, 'Final Closure'::character varying])::text[]))),
    CONSTRAINT chk_financial_period_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_approvals OWNER TO postgres;

--
-- TOC entry 609 (class 1259 OID 38002)
-- Name: financial_period_approvals_period_approval_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_approvals_period_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_approvals_period_approval_id_seq OWNER TO postgres;

--
-- TOC entry 8522 (class 0 OID 0)
-- Dependencies: 609
-- Name: financial_period_approvals_period_approval_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_approvals_period_approval_id_seq OWNED BY finance.financial_period_approvals.period_approval_id;


--
-- TOC entry 601 (class 1259 OID 37905)
-- Name: financial_period_closures; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_closures (
    period_closure_id integer NOT NULL,
    closure_reference character varying(50) NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    closure_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    closure_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    submitted_at timestamp with time zone,
    reviewed_at timestamp with time zone,
    approved_at timestamp with time zone,
    closed_at timestamp with time zone,
    CONSTRAINT chk_financial_period_dates CHECK ((period_end >= period_start)),
    CONSTRAINT chk_financial_period_status CHECK (((closure_status)::text = ANY ((ARRAY['Draft'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Closed'::character varying, 'Reopened'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_closures OWNER TO postgres;

--
-- TOC entry 600 (class 1259 OID 37904)
-- Name: financial_period_closures_period_closure_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_closures_period_closure_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_closures_period_closure_id_seq OWNER TO postgres;

--
-- TOC entry 8524 (class 0 OID 0)
-- Dependencies: 600
-- Name: financial_period_closures_period_closure_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_closures_period_closure_id_seq OWNED BY finance.financial_period_closures.period_closure_id;


--
-- TOC entry 605 (class 1259 OID 37963)
-- Name: financial_period_control_templates; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_control_templates (
    template_id integer NOT NULL,
    control_reference character varying(50) NOT NULL,
    control_name character varying(150) NOT NULL,
    control_description text NOT NULL,
    control_category character varying(50) NOT NULL,
    is_mandatory boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    display_order integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_period_control_category CHECK (((control_category)::text = ANY ((ARRAY['Bank Reconciliation'::character varying, 'Accounts Payable'::character varying, 'Accounts Receivable'::character varying, 'Inventory'::character varying, 'Sales'::character varying, 'Expenses'::character varying, 'Production'::character varying, 'Financial Reporting'::character varying, 'Management Review'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_control_templates OWNER TO postgres;

--
-- TOC entry 604 (class 1259 OID 37962)
-- Name: financial_period_control_templates_template_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_control_templates_template_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_control_templates_template_id_seq OWNER TO postgres;

--
-- TOC entry 8526 (class 0 OID 0)
-- Dependencies: 604
-- Name: financial_period_control_templates_template_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_control_templates_template_id_seq OWNED BY finance.financial_period_control_templates.template_id;


--
-- TOC entry 618 (class 1259 OID 38131)
-- Name: financial_period_follow_up_history; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_follow_up_history (
    history_id integer NOT NULL,
    follow_up_id integer NOT NULL,
    previous_status character varying(20),
    new_status character varying(20) NOT NULL,
    changed_by integer,
    change_notes text,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    action_type character varying(30) DEFAULT 'Status Change'::character varying NOT NULL,
    CONSTRAINT chk_follow_up_history_new_status CHECK (((new_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying, 'Deferred'::character varying])::text[]))),
    CONSTRAINT financial_period_follow_up_history_action_type_check CHECK (((action_type)::text = ANY ((ARRAY['Status Change'::character varying, 'Reopening'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_follow_up_history OWNER TO postgres;

--
-- TOC entry 617 (class 1259 OID 38130)
-- Name: financial_period_follow_up_history_history_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_follow_up_history_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_follow_up_history_history_id_seq OWNER TO postgres;

--
-- TOC entry 8528 (class 0 OID 0)
-- Dependencies: 617
-- Name: financial_period_follow_up_history_history_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_follow_up_history_history_id_seq OWNED BY finance.financial_period_follow_up_history.history_id;


--
-- TOC entry 614 (class 1259 OID 38083)
-- Name: financial_period_follow_ups; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_follow_ups (
    follow_up_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    follow_up_reference character varying(50) NOT NULL,
    control_reference character varying(30),
    issue_title character varying(150) NOT NULL,
    issue_description text NOT NULL,
    priority character varying(20) DEFAULT 'Medium'::character varying NOT NULL,
    follow_up_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    assigned_to integer NOT NULL,
    raised_by integer NOT NULL,
    due_date date,
    resolution_notes text,
    resolution_evidence_reference character varying(100),
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reopening_reason text,
    CONSTRAINT chk_follow_up_resolution_evidence CHECK ((((follow_up_status)::text <> ALL ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) OR ((NULLIF(TRIM(BOTH FROM resolution_notes), ''::text) IS NOT NULL) AND (NULLIF(TRIM(BOTH FROM resolution_evidence_reference), ''::text) IS NOT NULL) AND (resolved_at IS NOT NULL)))),
    CONSTRAINT financial_period_follow_ups_follow_up_status_check CHECK (((follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying, 'Deferred'::character varying])::text[]))),
    CONSTRAINT financial_period_follow_ups_priority_check CHECK (((priority)::text = ANY ((ARRAY['Low'::character varying, 'Medium'::character varying, 'High'::character varying, 'Critical'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_follow_ups OWNER TO postgres;

--
-- TOC entry 613 (class 1259 OID 38082)
-- Name: financial_period_follow_ups_follow_up_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_follow_ups_follow_up_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_follow_ups_follow_up_id_seq OWNER TO postgres;

--
-- TOC entry 8530 (class 0 OID 0)
-- Dependencies: 613
-- Name: financial_period_follow_ups_follow_up_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_follow_ups_follow_up_id_seq OWNED BY finance.financial_period_follow_ups.follow_up_id;


--
-- TOC entry 603 (class 1259 OID 37935)
-- Name: financial_period_reconciliation_checklist; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_period_reconciliation_checklist (
    checklist_id integer NOT NULL,
    period_closure_id integer NOT NULL,
    control_reference character varying(50) NOT NULL,
    control_name character varying(150) NOT NULL,
    control_description text,
    completion_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    completed_by integer,
    reviewed_by integer,
    completion_notes text,
    evidence_reference character varying(150),
    completed_at timestamp with time zone,
    reviewed_at timestamp with time zone,
    review_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    review_notes text,
    is_mandatory boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_period_checklist_status CHECK (((completion_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Requires Attention'::character varying, 'Not Applicable'::character varying])::text[]))),
    CONSTRAINT chk_period_control_review_status CHECK (((review_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.financial_period_reconciliation_checklist OWNER TO postgres;

--
-- TOC entry 602 (class 1259 OID 37934)
-- Name: financial_period_reconciliation_checklist_checklist_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.financial_period_reconciliation_checklist_checklist_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.financial_period_reconciliation_checklist_checklist_id_seq OWNER TO postgres;

--
-- TOC entry 8532 (class 0 OID 0)
-- Dependencies: 602
-- Name: financial_period_reconciliation_checklist_checklist_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.financial_period_reconciliation_checklist_checklist_id_seq OWNED BY finance.financial_period_reconciliation_checklist.checklist_id;


--
-- TOC entry 348 (class 1259 OID 34429)
-- Name: financial_periods; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.financial_periods (
    financial_period_id integer NOT NULL,
    period_name character varying(100) NOT NULL,
    period_type character varying(20) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    period_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    created_by integer NOT NULL,
    closed_by integer,
    closed_at timestamp with time zone,
    reopened_by integer,
    reopened_at timestamp with time zone,
    reopening_reason text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_financial_period_dates CHECK ((end_date >= start_date)),
    CONSTRAINT chk_financial_period_name CHECK ((length(TRIM(BOTH FROM period_name)) > 0)),
    CONSTRAINT chk_financial_period_status CHECK (((period_status)::text = ANY ((ARRAY['Open'::character varying, 'Closed'::character varying, 'Reopened'::character varying])::text[]))),
    CONSTRAINT chk_financial_period_type CHECK (((period_type)::text = ANY ((ARRAY['Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying, 'Quarterly'::character varying, 'Yearly'::character varying, 'Custom'::character varying])::text[])))
);


ALTER TABLE finance.financial_periods OWNER TO postgres;

--
-- TOC entry 347 (class 1259 OID 34428)
-- Name: financial_periods_financial_period_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.financial_periods ALTER COLUMN financial_period_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.financial_periods_financial_period_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 388 (class 1259 OID 35017)
-- Name: goods_received_note_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.goods_received_note_items (
    grn_item_id integer NOT NULL,
    grn_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    quantity_received numeric(14,3) NOT NULL,
    quantity_accepted numeric(14,3) DEFAULT 0 NOT NULL,
    quantity_rejected numeric(14,3) DEFAULT 0 NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    rejection_reason text,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_grn_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_grn_quantity_accepted CHECK ((quantity_accepted >= (0)::numeric)),
    CONSTRAINT chk_grn_quantity_balance CHECK (((quantity_accepted + quantity_rejected) <= quantity_received)),
    CONSTRAINT chk_grn_quantity_received CHECK ((quantity_received > (0)::numeric)),
    CONSTRAINT chk_grn_quantity_rejected CHECK ((quantity_rejected >= (0)::numeric))
);


ALTER TABLE finance.goods_received_note_items OWNER TO postgres;

--
-- TOC entry 387 (class 1259 OID 35016)
-- Name: goods_received_note_items_grn_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.goods_received_note_items ALTER COLUMN grn_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.goods_received_note_items_grn_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 386 (class 1259 OID 34986)
-- Name: goods_received_notes; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.goods_received_notes (
    grn_id integer NOT NULL,
    grn_reference character varying(50) NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_id integer NOT NULL,
    received_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    received_by integer NOT NULL,
    delivery_note_reference character varying(100),
    inspection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    grn_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_grn_inspection_status CHECK (((inspection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_grn_status CHECK (((grn_status)::text = ANY ((ARRAY['Draft'::character varying, 'Under Inspection'::character varying, 'Accepted'::character varying, 'Partially Accepted'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE finance.goods_received_notes OWNER TO postgres;

--
-- TOC entry 385 (class 1259 OID 34985)
-- Name: goods_received_notes_grn_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.goods_received_notes ALTER COLUMN grn_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.goods_received_notes_grn_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 350 (class 1259 OID 34459)
-- Name: journal_entries; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.journal_entries (
    journal_entry_id integer NOT NULL,
    journal_reference character varying(50) NOT NULL,
    financial_period_id integer NOT NULL,
    journal_date date NOT NULL,
    description text NOT NULL,
    source_type character varying(50),
    source_reference character varying(100),
    entry_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    posted_by integer,
    posted_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_description CHECK ((length(TRIM(BOTH FROM description)) > 0)),
    CONSTRAINT chk_journal_entry_status CHECK (((entry_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Posted'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE finance.journal_entries OWNER TO postgres;

--
-- TOC entry 349 (class 1259 OID 34458)
-- Name: journal_entries_journal_entry_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.journal_entries ALTER COLUMN journal_entry_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_entries_journal_entry_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 352 (class 1259 OID 34494)
-- Name: journal_entry_lines; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.journal_entry_lines (
    journal_line_id integer NOT NULL,
    journal_entry_id integer NOT NULL,
    account_id integer NOT NULL,
    line_description text,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    currency_id integer NOT NULL,
    exchange_rate numeric(18,6) DEFAULT 1 NOT NULL,
    base_currency_debit numeric(14,2) DEFAULT 0 NOT NULL,
    base_currency_credit numeric(14,2) DEFAULT 0 NOT NULL,
    line_number integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_line_base_amounts CHECK ((((base_currency_debit > (0)::numeric) AND (base_currency_credit = (0)::numeric)) OR ((base_currency_credit > (0)::numeric) AND (base_currency_debit = (0)::numeric)))),
    CONSTRAINT chk_journal_line_debit_credit CHECK ((((debit_amount > (0)::numeric) AND (credit_amount = (0)::numeric)) OR ((credit_amount > (0)::numeric) AND (debit_amount = (0)::numeric)))),
    CONSTRAINT chk_journal_line_exchange_rate CHECK ((exchange_rate > (0)::numeric)),
    CONSTRAINT chk_journal_line_number CHECK ((line_number > 0))
);


ALTER TABLE finance.journal_entry_lines OWNER TO postgres;

--
-- TOC entry 351 (class 1259 OID 34493)
-- Name: journal_entry_lines_journal_line_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.journal_entry_lines ALTER COLUMN journal_line_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_entry_lines_journal_line_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 354 (class 1259 OID 34529)
-- Name: journal_reversals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.journal_reversals (
    reversal_id integer NOT NULL,
    original_journal_entry_id integer NOT NULL,
    reversal_journal_entry_id integer NOT NULL,
    reversal_reason text NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    reversal_date date NOT NULL,
    reversal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_journal_not_reversed_by_itself CHECK ((original_journal_entry_id <> reversal_journal_entry_id)),
    CONSTRAINT chk_journal_reversal_reason CHECK ((length(TRIM(BOTH FROM reversal_reason)) > 0)),
    CONSTRAINT chk_journal_reversal_status CHECK (((reversal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Completed'::character varying])::text[])))
);


ALTER TABLE finance.journal_reversals OWNER TO postgres;

--
-- TOC entry 353 (class 1259 OID 34528)
-- Name: journal_reversals_reversal_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.journal_reversals ALTER COLUMN reversal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.journal_reversals_reversal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 308 (class 1259 OID 33829)
-- Name: payment_evidence; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.payment_evidence (
    evidence_id integer NOT NULL,
    payment_id integer NOT NULL,
    evidence_type character varying(30) NOT NULL,
    file_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    evidence_notes text,
    CONSTRAINT chk_payment_evidence_file CHECK (((length(TRIM(BOTH FROM file_name)) > 0) AND (length(TRIM(BOTH FROM file_location)) > 0))),
    CONSTRAINT chk_payment_evidence_type CHECK (((evidence_type)::text = ANY ((ARRAY['Bank Transfer Receipt'::character varying, 'POS Receipt'::character varying, 'Cash Receipt'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.payment_evidence OWNER TO postgres;

--
-- TOC entry 307 (class 1259 OID 33828)
-- Name: payment_evidence_evidence_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.payment_evidence ALTER COLUMN evidence_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.payment_evidence_evidence_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 338 (class 1259 OID 34293)
-- Name: petty_cash_claim_documents; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.petty_cash_claim_documents (
    document_id integer NOT NULL,
    claim_id integer NOT NULL,
    document_type character varying(40) NOT NULL,
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_petty_claim_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_petty_claim_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_petty_claim_document_type CHECK (((document_type)::text = ANY ((ARRAY['Purchase Receipt'::character varying, 'Invoice'::character varying, 'Payment Evidence'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.petty_cash_claim_documents OWNER TO postgres;

--
-- TOC entry 337 (class 1259 OID 34292)
-- Name: petty_cash_claim_documents_document_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.petty_cash_claim_documents ALTER COLUMN document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_claim_documents_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 336 (class 1259 OID 34257)
-- Name: petty_cash_expense_claims; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.petty_cash_expense_claims (
    claim_id integer NOT NULL,
    claim_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    petty_cash_transaction_id integer,
    employee_id integer NOT NULL,
    expense_category character varying(100) NOT NULL,
    expense_description text NOT NULL,
    claimed_amount numeric(14,2) NOT NULL,
    claim_date date DEFAULT CURRENT_DATE NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    review_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_claim_amount CHECK ((claimed_amount > (0)::numeric)),
    CONSTRAINT chk_petty_cash_claim_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0)),
    CONSTRAINT chk_petty_cash_claim_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Paid'::character varying])::text[])))
);


ALTER TABLE finance.petty_cash_expense_claims OWNER TO postgres;

--
-- TOC entry 335 (class 1259 OID 34256)
-- Name: petty_cash_expense_claims_claim_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.petty_cash_expense_claims ALTER COLUMN claim_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_expense_claims_claim_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 332 (class 1259 OID 34191)
-- Name: petty_cash_funds; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.petty_cash_funds (
    petty_cash_fund_id integer NOT NULL,
    fund_reference character varying(50) NOT NULL,
    fund_name character varying(100) NOT NULL,
    fund_location character varying(150),
    opening_balance numeric(14,2) DEFAULT 0 NOT NULL,
    current_balance numeric(14,2) DEFAULT 0 NOT NULL,
    currency_code character varying(3) DEFAULT 'NGN'::character varying NOT NULL,
    custodian_employee_id integer NOT NULL,
    fund_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_currency CHECK ((length(TRIM(BOTH FROM currency_code)) = 3)),
    CONSTRAINT chk_petty_cash_current_balance CHECK ((current_balance >= (0)::numeric)),
    CONSTRAINT chk_petty_cash_fund_name CHECK ((length(TRIM(BOTH FROM fund_name)) > 0)),
    CONSTRAINT chk_petty_cash_opening_balance CHECK ((opening_balance >= (0)::numeric)),
    CONSTRAINT chk_petty_cash_status CHECK (((fund_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Closed'::character varying])::text[])))
);


ALTER TABLE finance.petty_cash_funds OWNER TO postgres;

--
-- TOC entry 331 (class 1259 OID 34190)
-- Name: petty_cash_funds_petty_cash_fund_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.petty_cash_funds ALTER COLUMN petty_cash_fund_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_funds_petty_cash_fund_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 340 (class 1259 OID 34315)
-- Name: petty_cash_replenishments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.petty_cash_replenishments (
    replenishment_id integer NOT NULL,
    replenishment_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    replenishment_amount numeric(14,2) NOT NULL,
    replenishment_date date NOT NULL,
    bank_account_id integer,
    bank_transaction_id integer,
    requested_by integer NOT NULL,
    approved_by integer,
    processed_by integer,
    replenishment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    replenishment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_replenishment_amount CHECK ((replenishment_amount > (0)::numeric)),
    CONSTRAINT chk_petty_replenishment_status CHECK (((replenishment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Completed'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.petty_cash_replenishments OWNER TO postgres;

--
-- TOC entry 339 (class 1259 OID 34314)
-- Name: petty_cash_replenishments_replenishment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.petty_cash_replenishments ALTER COLUMN replenishment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_replenishments_replenishment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 334 (class 1259 OID 34215)
-- Name: petty_cash_transactions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.petty_cash_transactions (
    petty_cash_transaction_id integer NOT NULL,
    transaction_reference character varying(50) NOT NULL,
    petty_cash_fund_id integer NOT NULL,
    transaction_type character varying(30) NOT NULL,
    transaction_amount numeric(14,2) NOT NULL,
    transaction_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    transaction_description text NOT NULL,
    related_employee_id integer,
    related_expense_request_id integer,
    recorded_by integer NOT NULL,
    approved_by integer,
    transaction_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_petty_cash_transaction_amount CHECK ((transaction_amount > (0)::numeric)),
    CONSTRAINT chk_petty_cash_transaction_description CHECK ((length(TRIM(BOTH FROM transaction_description)) > 0)),
    CONSTRAINT chk_petty_cash_transaction_status CHECK (((transaction_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Completed'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[]))),
    CONSTRAINT chk_petty_cash_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Cash Issued'::character varying, 'Expense'::character varying, 'Cash Returned'::character varying, 'Replenishment'::character varying, 'Adjustment'::character varying])::text[])))
);


ALTER TABLE finance.petty_cash_transactions OWNER TO postgres;

--
-- TOC entry 333 (class 1259 OID 34214)
-- Name: petty_cash_transactions_petty_cash_transaction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.petty_cash_transactions ALTER COLUMN petty_cash_transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.petty_cash_transactions_petty_cash_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 384 (class 1259 OID 34966)
-- Name: purchase_order_approvals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.purchase_order_approvals (
    approval_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    approval_status character varying(20) NOT NULL,
    action_by integer NOT NULL,
    action_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_comments text,
    CONSTRAINT chk_po_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying])::text[])))
);


ALTER TABLE finance.purchase_order_approvals OWNER TO postgres;

--
-- TOC entry 383 (class 1259 OID 34965)
-- Name: purchase_order_approvals_approval_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.purchase_order_approvals ALTER COLUMN approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_order_approvals_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 382 (class 1259 OID 34942)
-- Name: purchase_order_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.purchase_order_items (
    purchase_order_item_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    purchase_request_item_id integer,
    item_description character varying(200) NOT NULL,
    ordered_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    agreed_unit_price numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((ordered_quantity * agreed_unit_price)) STORED,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_order_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_purchase_order_quantity CHECK ((ordered_quantity > (0)::numeric)),
    CONSTRAINT chk_purchase_order_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_purchase_order_unit_price CHECK ((agreed_unit_price >= (0)::numeric))
);


ALTER TABLE finance.purchase_order_items OWNER TO postgres;

--
-- TOC entry 381 (class 1259 OID 34941)
-- Name: purchase_order_items_purchase_order_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.purchase_order_items ALTER COLUMN purchase_order_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_order_items_purchase_order_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 380 (class 1259 OID 34895)
-- Name: purchase_orders; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.purchase_orders (
    purchase_order_id integer NOT NULL,
    purchase_order_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    supplier_id integer NOT NULL,
    selection_id integer,
    order_date date DEFAULT CURRENT_DATE NOT NULL,
    expected_delivery_date date,
    currency_id integer NOT NULL,
    order_total numeric(14,2) NOT NULL,
    payment_terms text,
    delivery_address text,
    purchase_order_status character varying(25) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_order_status CHECK (((purchase_order_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Sent to Supplier'::character varying, 'Partially Received'::character varying, 'Fully Received'::character varying, 'Cancelled'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_purchase_order_total CHECK ((order_total >= (0)::numeric))
);


ALTER TABLE finance.purchase_orders OWNER TO postgres;

--
-- TOC entry 379 (class 1259 OID 34894)
-- Name: purchase_orders_purchase_order_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.purchase_orders ALTER COLUMN purchase_order_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_orders_purchase_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 372 (class 1259 OID 34774)
-- Name: purchase_request_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.purchase_request_items (
    purchase_request_item_id integer NOT NULL,
    purchase_request_id integer NOT NULL,
    item_description character varying(200) NOT NULL,
    requested_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    estimated_unit_price numeric(14,2) DEFAULT 0 NOT NULL,
    estimated_total numeric(16,2) GENERATED ALWAYS AS ((requested_quantity * estimated_unit_price)) STORED,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_request_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_purchase_request_quantity CHECK ((requested_quantity > (0)::numeric)),
    CONSTRAINT chk_purchase_request_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_purchase_request_unit_price CHECK ((estimated_unit_price >= (0)::numeric))
);


ALTER TABLE finance.purchase_request_items OWNER TO postgres;

--
-- TOC entry 371 (class 1259 OID 34773)
-- Name: purchase_request_items_purchase_request_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.purchase_request_items ALTER COLUMN purchase_request_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_request_items_purchase_request_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 370 (class 1259 OID 34742)
-- Name: purchase_requests; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.purchase_requests (
    purchase_request_id integer NOT NULL,
    request_reference character varying(50) NOT NULL,
    department_id integer NOT NULL,
    requested_by integer NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    required_date date,
    request_reason text NOT NULL,
    priority_level character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_purchase_request_priority CHECK (((priority_level)::text = ANY ((ARRAY['Low'::character varying, 'Normal'::character varying, 'High'::character varying, 'Urgent'::character varying])::text[]))),
    CONSTRAINT chk_purchase_request_reason CHECK ((length(TRIM(BOTH FROM request_reason)) > 0)),
    CONSTRAINT chk_purchase_request_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE finance.purchase_requests OWNER TO postgres;

--
-- TOC entry 369 (class 1259 OID 34741)
-- Name: purchase_requests_purchase_request_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.purchase_requests ALTER COLUMN purchase_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.purchase_requests_purchase_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 410 (class 1259 OID 35357)
-- Name: supplier_account_reconciliations; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_account_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    statement_start_date date NOT NULL,
    statement_end_date date NOT NULL,
    supplier_statement_balance numeric(14,2) NOT NULL,
    erp_account_balance numeric(14,2) NOT NULL,
    balance_difference numeric(14,2) GENERATED ALWAYS AS ((supplier_statement_balance - erp_account_balance)) STORED,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    reconciliation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reconciliation_notes text,
    CONSTRAINT chk_supplier_reconciliation_dates CHECK ((statement_end_date >= statement_start_date)),
    CONSTRAINT chk_supplier_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Matched'::character varying, 'Discrepancy'::character varying, 'Resolved'::character varying])::text[])))
);


ALTER TABLE finance.supplier_account_reconciliations OWNER TO postgres;

--
-- TOC entry 409 (class 1259 OID 35356)
-- Name: supplier_account_reconciliations_reconciliation_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_account_reconciliations ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_account_reconciliations_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 408 (class 1259 OID 35311)
-- Name: supplier_account_transactions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_account_transactions (
    transaction_id integer NOT NULL,
    supplier_id integer NOT NULL,
    transaction_reference character varying(50) NOT NULL,
    transaction_type character varying(30) NOT NULL,
    supplier_invoice_id integer,
    supplier_payment_id integer,
    credit_note_id integer,
    transaction_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    debit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    credit_amount numeric(14,2) DEFAULT 0 NOT NULL,
    currency_id integer NOT NULL,
    transaction_description text,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_transaction_amounts CHECK (((debit_amount >= (0)::numeric) AND (credit_amount >= (0)::numeric) AND (NOT ((debit_amount > (0)::numeric) AND (credit_amount > (0)::numeric))) AND ((debit_amount > (0)::numeric) OR (credit_amount > (0)::numeric)))),
    CONSTRAINT chk_supplier_transaction_type CHECK (((transaction_type)::text = ANY ((ARRAY['Invoice'::character varying, 'Payment'::character varying, 'Credit Note'::character varying, 'Adjustment'::character varying])::text[])))
);


ALTER TABLE finance.supplier_account_transactions OWNER TO postgres;

--
-- TOC entry 407 (class 1259 OID 35310)
-- Name: supplier_account_transactions_transaction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_account_transactions ALTER COLUMN transaction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_account_transactions_transaction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 434 (class 1259 OID 35722)
-- Name: supplier_branch_contacts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_branch_contacts (
    branch_contact_id integer NOT NULL,
    supplier_branch_id integer NOT NULL,
    contact_name character varying(150) NOT NULL,
    job_title character varying(100),
    department character varying(100),
    phone_number character varying(30),
    email character varying(100),
    contact_role character varying(30) NOT NULL,
    is_primary_contact boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_branch_contact_name CHECK ((length(TRIM(BOTH FROM contact_name)) > 0)),
    CONSTRAINT chk_supplier_branch_contact_role CHECK (((contact_role)::text = ANY ((ARRAY['Sales'::character varying, 'Delivery'::character varying, 'Accounts'::character varying, 'Management'::character varying, 'General'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.supplier_branch_contacts OWNER TO postgres;

--
-- TOC entry 433 (class 1259 OID 35721)
-- Name: supplier_branch_contacts_branch_contact_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_branch_contacts ALTER COLUMN branch_contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_branch_contacts_branch_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 432 (class 1259 OID 35700)
-- Name: supplier_branches; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_branches (
    supplier_branch_id integer NOT NULL,
    supplier_id integer NOT NULL,
    branch_name character varying(150) NOT NULL,
    branch_code character varying(30),
    contact_person character varying(100),
    phone_number character varying(30),
    email character varying(100),
    address text NOT NULL,
    city character varying(100),
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    is_primary_branch boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_branch_address CHECK ((length(TRIM(BOTH FROM address)) > 0)),
    CONSTRAINT chk_supplier_branch_name CHECK ((length(TRIM(BOTH FROM branch_name)) > 0))
);


ALTER TABLE finance.supplier_branches OWNER TO postgres;

--
-- TOC entry 431 (class 1259 OID 35699)
-- Name: supplier_branches_supplier_branch_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_branches ALTER COLUMN supplier_branch_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_branches_supplier_branch_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 426 (class 1259 OID 35594)
-- Name: supplier_communications; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_communications (
    communication_id integer NOT NULL,
    supplier_id integer NOT NULL,
    communication_reference character varying(50) NOT NULL,
    communication_type character varying(30) NOT NULL,
    communication_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    subject character varying(200) NOT NULL,
    communication_details text NOT NULL,
    related_purchase_order_id integer,
    related_contract_id integer,
    recorded_by integer NOT NULL,
    follow_up_required boolean DEFAULT false NOT NULL,
    follow_up_date date,
    follow_up_status character varying(20) DEFAULT 'Not Required'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_communication_details CHECK ((length(TRIM(BOTH FROM communication_details)) > 0)),
    CONSTRAINT chk_supplier_communication_subject CHECK ((length(TRIM(BOTH FROM subject)) > 0)),
    CONSTRAINT chk_supplier_communication_type CHECK (((communication_type)::text = ANY ((ARRAY['Phone Call'::character varying, 'Email'::character varying, 'Meeting'::character varying, 'WhatsApp'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_follow_up_date CHECK (((follow_up_required = true) OR (follow_up_date IS NULL))),
    CONSTRAINT chk_supplier_follow_up_status CHECK (((follow_up_status)::text = ANY ((ARRAY['Not Required'::character varying, 'Pending'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE finance.supplier_communications OWNER TO postgres;

--
-- TOC entry 425 (class 1259 OID 35593)
-- Name: supplier_communications_communication_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_communications ALTER COLUMN communication_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_communications_communication_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 366 (class 1259 OID 34704)
-- Name: supplier_contacts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_contacts (
    supplier_contact_id integer NOT NULL,
    supplier_id integer NOT NULL,
    contact_person character varying(150),
    contact_type character varying(20) NOT NULL,
    contact_value character varying(150) NOT NULL,
    job_title character varying(100),
    is_primary boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_contact_type CHECK (((contact_type)::text = ANY ((ARRAY['Phone'::character varying, 'Email'::character varying, 'WhatsApp'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_contact_value CHECK ((length(TRIM(BOTH FROM contact_value)) > 0))
);


ALTER TABLE finance.supplier_contacts OWNER TO postgres;

--
-- TOC entry 365 (class 1259 OID 34703)
-- Name: supplier_contacts_supplier_contact_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_contacts ALTER COLUMN supplier_contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contacts_supplier_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 420 (class 1259 OID 35515)
-- Name: supplier_contract_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_contract_items (
    contract_item_id integer NOT NULL,
    contract_id integer NOT NULL,
    item_description character varying(200) NOT NULL,
    agreed_unit_price numeric(14,2) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    minimum_order_quantity numeric(14,3),
    maximum_order_quantity numeric(14,3),
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_contract_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_contract_item_price CHECK ((agreed_unit_price >= (0)::numeric)),
    CONSTRAINT chk_contract_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_contract_maximum_quantity CHECK (((maximum_order_quantity IS NULL) OR (maximum_order_quantity > (0)::numeric))),
    CONSTRAINT chk_contract_minimum_quantity CHECK (((minimum_order_quantity IS NULL) OR (minimum_order_quantity > (0)::numeric))),
    CONSTRAINT chk_contract_quantity_range CHECK (((minimum_order_quantity IS NULL) OR (maximum_order_quantity IS NULL) OR (maximum_order_quantity >= minimum_order_quantity)))
);


ALTER TABLE finance.supplier_contract_items OWNER TO postgres;

--
-- TOC entry 419 (class 1259 OID 35514)
-- Name: supplier_contract_items_contract_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_contract_items ALTER COLUMN contract_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contract_items_contract_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 422 (class 1259 OID 35535)
-- Name: supplier_contract_renewals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_contract_renewals (
    renewal_id integer NOT NULL,
    contract_id integer NOT NULL,
    renewal_reference character varying(50) NOT NULL,
    current_expiry_date date NOT NULL,
    proposed_start_date date NOT NULL,
    proposed_end_date date,
    proposed_contract_value numeric(14,2),
    renewal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    renewal_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_contract_renewal_dates CHECK (((proposed_end_date IS NULL) OR (proposed_end_date >= proposed_start_date))),
    CONSTRAINT chk_contract_renewal_status CHECK (((renewal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_contract_renewal_value CHECK (((proposed_contract_value IS NULL) OR (proposed_contract_value >= (0)::numeric)))
);


ALTER TABLE finance.supplier_contract_renewals OWNER TO postgres;

--
-- TOC entry 421 (class 1259 OID 35534)
-- Name: supplier_contract_renewals_renewal_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_contract_renewals ALTER COLUMN renewal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contract_renewals_renewal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 418 (class 1259 OID 35479)
-- Name: supplier_contracts; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_contracts (
    contract_id integer NOT NULL,
    contract_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    contract_title character varying(150) NOT NULL,
    contract_start_date date NOT NULL,
    contract_end_date date,
    contract_value numeric(14,2),
    currency_id integer,
    payment_terms text,
    delivery_terms text,
    contract_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    contract_document_location text,
    contract_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_contract_dates CHECK (((contract_end_date IS NULL) OR (contract_end_date >= contract_start_date))),
    CONSTRAINT chk_supplier_contract_status CHECK (((contract_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Active'::character varying, 'Expired'::character varying, 'Terminated'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_supplier_contract_title CHECK ((length(TRIM(BOTH FROM contract_title)) > 0)),
    CONSTRAINT chk_supplier_contract_value CHECK (((contract_value IS NULL) OR (contract_value >= (0)::numeric)))
);


ALTER TABLE finance.supplier_contracts OWNER TO postgres;

--
-- TOC entry 417 (class 1259 OID 35478)
-- Name: supplier_contracts_contract_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_contracts ALTER COLUMN contract_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_contracts_contract_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 416 (class 1259 OID 35439)
-- Name: supplier_corrective_actions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_corrective_actions (
    corrective_action_id integer NOT NULL,
    supplier_id integer NOT NULL,
    related_grn_id integer,
    related_inspection_id integer,
    issue_reference character varying(50) NOT NULL,
    issue_description text NOT NULL,
    corrective_action_required text NOT NULL,
    responsible_employee_id integer NOT NULL,
    target_completion_date date,
    action_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    resolution_details text,
    resolved_by integer,
    resolution_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_action_status CHECK (((action_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Resolved'::character varying, 'Closed'::character varying])::text[]))),
    CONSTRAINT chk_supplier_corrective_action CHECK ((length(TRIM(BOTH FROM corrective_action_required)) > 0)),
    CONSTRAINT chk_supplier_issue_description CHECK ((length(TRIM(BOTH FROM issue_description)) > 0))
);


ALTER TABLE finance.supplier_corrective_actions OWNER TO postgres;

--
-- TOC entry 415 (class 1259 OID 35438)
-- Name: supplier_corrective_actions_corrective_action_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_corrective_actions ALTER COLUMN corrective_action_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_corrective_actions_corrective_action_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 406 (class 1259 OID 35284)
-- Name: supplier_credit_note_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_credit_note_items (
    credit_note_item_id integer NOT NULL,
    credit_note_id integer NOT NULL,
    purchase_order_item_id integer,
    item_description character varying(200) NOT NULL,
    credited_quantity numeric(14,3) DEFAULT 0 NOT NULL,
    unit_of_measure character varying(30),
    credited_unit_amount numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((credited_quantity * credited_unit_amount)) STORED,
    adjustment_amount numeric(14,2) DEFAULT 0 NOT NULL,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_credit_item_adjustment CHECK ((adjustment_amount >= (0)::numeric)),
    CONSTRAINT chk_credit_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_credit_item_quantity CHECK ((credited_quantity >= (0)::numeric)),
    CONSTRAINT chk_credit_item_unit_amount CHECK ((credited_unit_amount >= (0)::numeric)),
    CONSTRAINT chk_credit_item_value CHECK (((credited_quantity > (0)::numeric) OR (adjustment_amount > (0)::numeric)))
);


ALTER TABLE finance.supplier_credit_note_items OWNER TO postgres;

--
-- TOC entry 405 (class 1259 OID 35283)
-- Name: supplier_credit_note_items_credit_note_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_credit_note_items ALTER COLUMN credit_note_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_credit_note_items_credit_note_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 404 (class 1259 OID 35241)
-- Name: supplier_credit_notes; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_credit_notes (
    credit_note_id integer NOT NULL,
    credit_note_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    supplier_invoice_id integer,
    credit_note_number character varying(100) NOT NULL,
    credit_note_date date DEFAULT CURRENT_DATE NOT NULL,
    credit_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    credit_reason character varying(30) NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    credit_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_credit_amount CHECK ((credit_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_credit_approval CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_supplier_credit_reason CHECK (((credit_reason)::text = ANY ((ARRAY['Damaged Goods'::character varying, 'Returned Goods'::character varying, 'Overcharge'::character varying, 'Discount'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.supplier_credit_notes OWNER TO postgres;

--
-- TOC entry 403 (class 1259 OID 35240)
-- Name: supplier_credit_notes_credit_note_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_credit_notes ALTER COLUMN credit_note_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_credit_notes_credit_note_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 390 (class 1259 OID 35043)
-- Name: supplier_delivery_inspections; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_delivery_inspections (
    inspection_id integer NOT NULL,
    grn_id integer NOT NULL,
    grn_item_id integer NOT NULL,
    inspection_type character varying(20) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    inspected_by integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    findings text,
    corrective_action text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_inspection_result CHECK (((inspection_result)::text = ANY ((ARRAY['Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_supplier_inspection_type CHECK (((inspection_type)::text = ANY ((ARRAY['Quantity'::character varying, 'Quality'::character varying])::text[])))
);


ALTER TABLE finance.supplier_delivery_inspections OWNER TO postgres;

--
-- TOC entry 389 (class 1259 OID 35042)
-- Name: supplier_delivery_inspections_inspection_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_delivery_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 436 (class 1259 OID 35740)
-- Name: supplier_delivery_schedules; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_delivery_schedules (
    delivery_schedule_id integer NOT NULL,
    supplier_id integer NOT NULL,
    supplier_branch_id integer,
    purchase_order_id integer,
    scheduled_delivery_date date NOT NULL,
    expected_delivery_time time without time zone,
    delivery_frequency character varying(20),
    delivery_status character varying(20) DEFAULT 'Scheduled'::character varying NOT NULL,
    confirmed_by_supplier boolean DEFAULT false NOT NULL,
    recorded_by integer NOT NULL,
    delivery_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_delivery_frequency CHECK (((delivery_frequency IS NULL) OR ((delivery_frequency)::text = ANY ((ARRAY['One Time'::character varying, 'Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying])::text[])))),
    CONSTRAINT chk_supplier_delivery_schedule_status CHECK (((delivery_status)::text = ANY ((ARRAY['Scheduled'::character varying, 'Confirmed'::character varying, 'Delayed'::character varying, 'Delivered'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE finance.supplier_delivery_schedules OWNER TO postgres;

--
-- TOC entry 435 (class 1259 OID 35739)
-- Name: supplier_delivery_schedules_delivery_schedule_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_delivery_schedules ALTER COLUMN delivery_schedule_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_schedules_delivery_schedule_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 392 (class 1259 OID 35070)
-- Name: supplier_delivery_shortages; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_delivery_shortages (
    shortage_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    grn_item_id integer,
    shortage_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    shortage_reason character varying(30) NOT NULL,
    reported_by integer NOT NULL,
    reported_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolution_status character varying(20) DEFAULT 'Outstanding'::character varying NOT NULL,
    resolution_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_shortage_quantity CHECK ((shortage_quantity > (0)::numeric)),
    CONSTRAINT chk_shortage_reason CHECK (((shortage_reason)::text = ANY ((ARRAY['Supplier Short Delivery'::character varying, 'Damaged Goods'::character varying, 'Quality Rejection'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_shortage_resolution CHECK (((resolution_status)::text = ANY ((ARRAY['Outstanding'::character varying, 'Partially Resolved'::character varying, 'Resolved'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_shortage_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0))
);


ALTER TABLE finance.supplier_delivery_shortages OWNER TO postgres;

--
-- TOC entry 391 (class 1259 OID 35069)
-- Name: supplier_delivery_shortages_shortage_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_delivery_shortages ALTER COLUMN shortage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_delivery_shortages_shortage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 424 (class 1259 OID 35565)
-- Name: supplier_documents; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_documents (
    supplier_document_id integer NOT NULL,
    supplier_id integer NOT NULL,
    document_type character varying(50) NOT NULL,
    document_reference character varying(100),
    document_name character varying(200) NOT NULL,
    file_location text NOT NULL,
    issue_date date,
    expiry_date date,
    verification_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    CONSTRAINT chk_supplier_document_dates CHECK (((expiry_date IS NULL) OR (issue_date IS NULL) OR (expiry_date >= issue_date))),
    CONSTRAINT chk_supplier_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_supplier_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_supplier_document_status CHECK (((verification_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Expired'::character varying])::text[])))
);


ALTER TABLE finance.supplier_documents OWNER TO postgres;

--
-- TOC entry 423 (class 1259 OID 35564)
-- Name: supplier_documents_supplier_document_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_documents ALTER COLUMN supplier_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_documents_supplier_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 368 (class 1259 OID 34720)
-- Name: supplier_evaluations; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_evaluations (
    evaluation_id integer NOT NULL,
    supplier_id integer NOT NULL,
    evaluation_date date DEFAULT CURRENT_DATE NOT NULL,
    price_score numeric(5,2) NOT NULL,
    quality_score numeric(5,2) NOT NULL,
    reliability_score numeric(5,2) NOT NULL,
    delivery_score numeric(5,2) NOT NULL,
    overall_score numeric(5,2) GENERATED ALWAYS AS (((((price_score + quality_score) + reliability_score) + delivery_score) / (4)::numeric)) STORED,
    evaluation_comments text,
    evaluated_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_evaluation_scores CHECK ((((price_score >= (0)::numeric) AND (price_score <= (100)::numeric)) AND ((quality_score >= (0)::numeric) AND (quality_score <= (100)::numeric)) AND ((reliability_score >= (0)::numeric) AND (reliability_score <= (100)::numeric)) AND ((delivery_score >= (0)::numeric) AND (delivery_score <= (100)::numeric))))
);


ALTER TABLE finance.supplier_evaluations OWNER TO postgres;

--
-- TOC entry 367 (class 1259 OID 34719)
-- Name: supplier_evaluations_evaluation_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_evaluations ALTER COLUMN evaluation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_evaluations_evaluation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 396 (class 1259 OID 35137)
-- Name: supplier_invoice_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_invoice_items (
    supplier_invoice_item_id integer NOT NULL,
    supplier_invoice_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    item_description character varying(200) NOT NULL,
    invoiced_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    invoiced_unit_price numeric(14,2) NOT NULL,
    line_total numeric(16,2) GENERATED ALWAYS AS ((invoiced_quantity * invoiced_unit_price)) STORED,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_invoice_item_description CHECK ((length(TRIM(BOTH FROM item_description)) > 0)),
    CONSTRAINT chk_supplier_invoice_item_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_supplier_invoice_quantity CHECK ((invoiced_quantity > (0)::numeric)),
    CONSTRAINT chk_supplier_invoice_unit_price CHECK ((invoiced_unit_price >= (0)::numeric))
);


ALTER TABLE finance.supplier_invoice_items OWNER TO postgres;

--
-- TOC entry 395 (class 1259 OID 35136)
-- Name: supplier_invoice_items_supplier_invoice_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_invoice_items ALTER COLUMN supplier_invoice_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_invoice_items_supplier_invoice_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 394 (class 1259 OID 35100)
-- Name: supplier_invoices; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_invoices (
    supplier_invoice_id integer NOT NULL,
    invoice_reference character varying(50) NOT NULL,
    supplier_id integer NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_invoice_number character varying(100) NOT NULL,
    invoice_date date NOT NULL,
    due_date date,
    invoice_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    verification_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    verification_date timestamp with time zone,
    verification_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_invoice_amount CHECK ((invoice_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_invoice_dates CHECK (((due_date IS NULL) OR (due_date >= invoice_date))),
    CONSTRAINT chk_supplier_invoice_status CHECK (((verification_status)::text = ANY ((ARRAY['Pending'::character varying, 'Verified'::character varying, 'Rejected'::character varying, 'Disputed'::character varying])::text[])))
);


ALTER TABLE finance.supplier_invoices OWNER TO postgres;

--
-- TOC entry 393 (class 1259 OID 35099)
-- Name: supplier_invoices_supplier_invoice_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_invoices ALTER COLUMN supplier_invoice_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_invoices_supplier_invoice_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 400 (class 1259 OID 35200)
-- Name: supplier_payment_approvals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_payment_approvals (
    approval_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    approval_status character varying(20) NOT NULL,
    action_by integer NOT NULL,
    action_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_comments text,
    CONSTRAINT chk_supplier_payment_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying])::text[])))
);


ALTER TABLE finance.supplier_payment_approvals OWNER TO postgres;

--
-- TOC entry 399 (class 1259 OID 35199)
-- Name: supplier_payment_approvals_approval_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_payment_approvals ALTER COLUMN approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payment_approvals_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 402 (class 1259 OID 35220)
-- Name: supplier_payment_evidence; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_payment_evidence (
    evidence_id integer NOT NULL,
    supplier_payment_id integer NOT NULL,
    evidence_type character varying(30) NOT NULL,
    evidence_reference character varying(100),
    file_name character varying(255),
    file_location text,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    evidence_notes text,
    CONSTRAINT chk_supplier_payment_evidence_source CHECK (((evidence_reference IS NOT NULL) OR (file_location IS NOT NULL))),
    CONSTRAINT chk_supplier_payment_evidence_type CHECK (((evidence_type)::text = ANY ((ARRAY['Bank Transfer Receipt'::character varying, 'Bank Confirmation'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.supplier_payment_evidence OWNER TO postgres;

--
-- TOC entry 401 (class 1259 OID 35219)
-- Name: supplier_payment_evidence_evidence_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_payment_evidence ALTER COLUMN evidence_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payment_evidence_evidence_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 569 (class 1259 OID 37549)
-- Name: supplier_payment_reversal_approvals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_payment_reversal_approvals (
    reversal_approval_id integer NOT NULL,
    reversal_id integer NOT NULL,
    approval_status character varying(30) NOT NULL,
    action_by integer NOT NULL,
    action_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reversal_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying])::text[])))
);


ALTER TABLE finance.supplier_payment_reversal_approvals OWNER TO postgres;

--
-- TOC entry 568 (class 1259 OID 37548)
-- Name: supplier_payment_reversal_approvals_reversal_approval_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.supplier_payment_reversal_approvals_reversal_approval_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.supplier_payment_reversal_approvals_reversal_approval_id_seq OWNER TO postgres;

--
-- TOC entry 8572 (class 0 OID 0)
-- Dependencies: 568
-- Name: supplier_payment_reversal_approvals_reversal_approval_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.supplier_payment_reversal_approvals_reversal_approval_id_seq OWNED BY finance.supplier_payment_reversal_approvals.reversal_approval_id;


--
-- TOC entry 567 (class 1259 OID 37519)
-- Name: supplier_payment_reversals; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_payment_reversals (
    reversal_id integer NOT NULL,
    reversal_reference character varying(50) NOT NULL,
    supplier_payment_id integer NOT NULL,
    reversal_reason character varying(100) NOT NULL,
    reversal_date date DEFAULT CURRENT_DATE NOT NULL,
    recorded_by integer NOT NULL,
    reversal_evidence_reference character varying(100),
    reversal_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_payment_reversal_reason CHECK (((reversal_reason)::text = ANY ((ARRAY['Bank Reversal'::character varying, 'Incorrect Payment'::character varying, 'Duplicate Payment'::character varying, 'Wrong Supplier'::character varying, 'Payment Returned'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.supplier_payment_reversals OWNER TO postgres;

--
-- TOC entry 566 (class 1259 OID 37518)
-- Name: supplier_payment_reversals_reversal_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

CREATE SEQUENCE finance.supplier_payment_reversals_reversal_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE finance.supplier_payment_reversals_reversal_id_seq OWNER TO postgres;

--
-- TOC entry 8574 (class 0 OID 0)
-- Dependencies: 566
-- Name: supplier_payment_reversals_reversal_id_seq; Type: SEQUENCE OWNED BY; Schema: finance; Owner: postgres
--

ALTER SEQUENCE finance.supplier_payment_reversals_reversal_id_seq OWNED BY finance.supplier_payment_reversals.reversal_id;


--
-- TOC entry 398 (class 1259 OID 35159)
-- Name: supplier_payments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_payments (
    supplier_payment_id integer NOT NULL,
    payment_reference character varying(50) NOT NULL,
    supplier_invoice_id integer NOT NULL,
    supplier_id integer NOT NULL,
    payment_amount numeric(14,2) NOT NULL,
    currency_id integer NOT NULL,
    payment_method character varying(30) DEFAULT 'Bank Transfer'::character varying NOT NULL,
    payment_date timestamp with time zone,
    payment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    payment_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_supplier_payment_method CHECK (((payment_method)::text = 'Bank Transfer'::text)),
    CONSTRAINT chk_supplier_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Paid'::character varying, 'Rejected'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE finance.supplier_payments OWNER TO postgres;

--
-- TOC entry 397 (class 1259 OID 35158)
-- Name: supplier_payments_supplier_payment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_payments ALTER COLUMN supplier_payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_payments_supplier_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 414 (class 1259 OID 35411)
-- Name: supplier_performance_reviews; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_performance_reviews (
    performance_review_id integer NOT NULL,
    supplier_id integer NOT NULL,
    review_period_start date NOT NULL,
    review_period_end date NOT NULL,
    price_score numeric(5,2) NOT NULL,
    quality_score numeric(5,2) NOT NULL,
    reliability_score numeric(5,2) NOT NULL,
    delivery_score numeric(5,2) NOT NULL,
    overall_score numeric(5,2) GENERATED ALWAYS AS (((((price_score + quality_score) + reliability_score) + delivery_score) / (4)::numeric)) STORED,
    reviewed_by integer NOT NULL,
    review_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_review_period CHECK ((review_period_end >= review_period_start)),
    CONSTRAINT chk_supplier_review_scores CHECK ((((price_score >= (0)::numeric) AND (price_score <= (100)::numeric)) AND ((quality_score >= (0)::numeric) AND (quality_score <= (100)::numeric)) AND ((reliability_score >= (0)::numeric) AND (reliability_score <= (100)::numeric)) AND ((delivery_score >= (0)::numeric) AND (delivery_score <= (100)::numeric))))
);


ALTER TABLE finance.supplier_performance_reviews OWNER TO postgres;

--
-- TOC entry 413 (class 1259 OID 35410)
-- Name: supplier_performance_reviews_performance_review_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_performance_reviews ALTER COLUMN performance_review_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_performance_reviews_performance_review_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 376 (class 1259 OID 34829)
-- Name: supplier_quotation_items; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_quotation_items (
    quotation_item_id integer NOT NULL,
    quotation_id integer NOT NULL,
    purchase_request_item_id integer NOT NULL,
    quoted_quantity numeric(14,3) NOT NULL,
    unit_of_measure character varying(30) NOT NULL,
    quoted_unit_price numeric(14,2) NOT NULL,
    quoted_line_total numeric(16,2) GENERATED ALWAYS AS ((quoted_quantity * quoted_unit_price)) STORED,
    item_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quoted_quantity CHECK ((quoted_quantity > (0)::numeric)),
    CONSTRAINT chk_quoted_unit CHECK ((length(TRIM(BOTH FROM unit_of_measure)) > 0)),
    CONSTRAINT chk_quoted_unit_price CHECK ((quoted_unit_price >= (0)::numeric))
);


ALTER TABLE finance.supplier_quotation_items OWNER TO postgres;

--
-- TOC entry 375 (class 1259 OID 34828)
-- Name: supplier_quotation_items_quotation_item_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_quotation_items ALTER COLUMN quotation_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_quotation_items_quotation_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 374 (class 1259 OID 34794)
-- Name: supplier_quotations; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_quotations (
    quotation_id integer NOT NULL,
    quotation_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    supplier_id integer NOT NULL,
    quotation_date date NOT NULL,
    validity_date date,
    currency_id integer NOT NULL,
    quoted_total numeric(14,2) NOT NULL,
    delivery_period character varying(100),
    payment_terms text,
    quotation_status character varying(20) DEFAULT 'Received'::character varying NOT NULL,
    received_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quotation_dates CHECK (((validity_date IS NULL) OR (validity_date >= quotation_date))),
    CONSTRAINT chk_quotation_status CHECK (((quotation_status)::text = ANY ((ARRAY['Received'::character varying, 'Under Review'::character varying, 'Selected'::character varying, 'Rejected'::character varying, 'Expired'::character varying])::text[]))),
    CONSTRAINT chk_quotation_total CHECK ((quoted_total >= (0)::numeric))
);


ALTER TABLE finance.supplier_quotations OWNER TO postgres;

--
-- TOC entry 373 (class 1259 OID 34793)
-- Name: supplier_quotations_quotation_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_quotations ALTER COLUMN quotation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_quotations_quotation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 412 (class 1259 OID 35387)
-- Name: supplier_reconciliation_discrepancies; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_reconciliation_discrepancies (
    discrepancy_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    discrepancy_type character varying(30) NOT NULL,
    reference_number character varying(100),
    discrepancy_amount numeric(14,2) NOT NULL,
    discrepancy_description text NOT NULL,
    resolution_status character varying(20) DEFAULT 'Outstanding'::character varying NOT NULL,
    resolution_action text,
    resolved_by integer,
    resolution_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_discrepancy_amount CHECK ((discrepancy_amount <> (0)::numeric)),
    CONSTRAINT chk_supplier_discrepancy_description CHECK ((length(TRIM(BOTH FROM discrepancy_description)) > 0)),
    CONSTRAINT chk_supplier_discrepancy_status CHECK (((resolution_status)::text = ANY ((ARRAY['Outstanding'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Written Off'::character varying])::text[]))),
    CONSTRAINT chk_supplier_discrepancy_type CHECK (((discrepancy_type)::text = ANY ((ARRAY['Missing Invoice'::character varying, 'Missing Payment'::character varying, 'Missing Credit Note'::character varying, 'Incorrect Amount'::character varying, 'Duplicate Transaction'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE finance.supplier_reconciliation_discrepancies OWNER TO postgres;

--
-- TOC entry 411 (class 1259 OID 35386)
-- Name: supplier_reconciliation_discrepancies_discrepancy_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_reconciliation_discrepancies ALTER COLUMN discrepancy_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_reconciliation_discrepancies_discrepancy_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 430 (class 1259 OID 35663)
-- Name: supplier_restrictions; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_restrictions (
    restriction_id integer NOT NULL,
    supplier_id integer NOT NULL,
    restriction_reference character varying(50) NOT NULL,
    restriction_type character varying(20) NOT NULL,
    restriction_reason text NOT NULL,
    effective_date date DEFAULT CURRENT_DATE NOT NULL,
    review_date date,
    restriction_status character varying(20) DEFAULT 'Pending Approval'::character varying NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    reinstated_by integer,
    reinstatement_date timestamp with time zone,
    management_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_restriction_reason CHECK ((length(TRIM(BOTH FROM restriction_reason)) > 0)),
    CONSTRAINT chk_supplier_restriction_review_date CHECK (((review_date IS NULL) OR (review_date >= effective_date))),
    CONSTRAINT chk_supplier_restriction_status CHECK (((restriction_status)::text = ANY ((ARRAY['Pending Approval'::character varying, 'Active'::character varying, 'Under Review'::character varying, 'Lifted'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_supplier_restriction_type CHECK (((restriction_type)::text = ANY ((ARRAY['Temporary Suspension'::character varying, 'Permanent Blacklist'::character varying])::text[])))
);


ALTER TABLE finance.supplier_restrictions OWNER TO postgres;

--
-- TOC entry 429 (class 1259 OID 35662)
-- Name: supplier_restrictions_restriction_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_restrictions ALTER COLUMN restriction_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_restrictions_restriction_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 428 (class 1259 OID 35633)
-- Name: supplier_risk_assessments; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_risk_assessments (
    risk_assessment_id integer NOT NULL,
    supplier_id integer NOT NULL,
    assessment_reference character varying(50) NOT NULL,
    risk_category character varying(30) NOT NULL,
    risk_description text NOT NULL,
    likelihood_score integer NOT NULL,
    impact_score integer NOT NULL,
    risk_score integer GENERATED ALWAYS AS ((likelihood_score * impact_score)) STORED,
    risk_level character varying(20) NOT NULL,
    mitigation_action text,
    assessment_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    assessed_by integer NOT NULL,
    assessment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_date date,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_risk_category CHECK (((risk_category)::text = ANY ((ARRAY['Delivery'::character varying, 'Quality'::character varying, 'Financial'::character varying, 'Compliance'::character varying, 'Pricing'::character varying, 'Operational'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_supplier_risk_description CHECK ((length(TRIM(BOTH FROM risk_description)) > 0)),
    CONSTRAINT chk_supplier_risk_impact CHECK (((impact_score >= 1) AND (impact_score <= 5))),
    CONSTRAINT chk_supplier_risk_level CHECK (((risk_level)::text = ANY ((ARRAY['Low'::character varying, 'Medium'::character varying, 'High'::character varying, 'Critical'::character varying])::text[]))),
    CONSTRAINT chk_supplier_risk_likelihood CHECK (((likelihood_score >= 1) AND (likelihood_score <= 5))),
    CONSTRAINT chk_supplier_risk_status CHECK (((assessment_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Review'::character varying, 'Mitigated'::character varying, 'Closed'::character varying])::text[])))
);


ALTER TABLE finance.supplier_risk_assessments OWNER TO postgres;

--
-- TOC entry 427 (class 1259 OID 35632)
-- Name: supplier_risk_assessments_risk_assessment_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_risk_assessments ALTER COLUMN risk_assessment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_risk_assessments_risk_assessment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 378 (class 1259 OID 34854)
-- Name: supplier_selections; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.supplier_selections (
    selection_id integer NOT NULL,
    selection_reference character varying(50) NOT NULL,
    purchase_request_id integer NOT NULL,
    quotation_id integer NOT NULL,
    supplier_id integer NOT NULL,
    selection_reason text NOT NULL,
    selected_by integer NOT NULL,
    selection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    selection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    review_comments text,
    CONSTRAINT chk_supplier_selection_reason CHECK ((length(TRIM(BOTH FROM selection_reason)) > 0)),
    CONSTRAINT chk_supplier_selection_status CHECK (((selection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE finance.supplier_selections OWNER TO postgres;

--
-- TOC entry 377 (class 1259 OID 34853)
-- Name: supplier_selections_selection_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.supplier_selections ALTER COLUMN selection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.supplier_selections_selection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 364 (class 1259 OID 34676)
-- Name: suppliers; Type: TABLE; Schema: finance; Owner: postgres
--

CREATE TABLE finance.suppliers (
    supplier_id integer NOT NULL,
    supplier_reference character varying(50) NOT NULL,
    supplier_name character varying(150) NOT NULL,
    supplier_type character varying(30) DEFAULT 'Individual'::character varying NOT NULL,
    contact_person character varying(150),
    phone_number character varying(30),
    email character varying(150),
    address text,
    city character varying(100),
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    currency_id integer NOT NULL,
    payment_terms character varying(100),
    supplier_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_supplier_name CHECK ((length(TRIM(BOTH FROM supplier_name)) > 0)),
    CONSTRAINT chk_supplier_status CHECK (((supplier_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying, 'Blacklisted'::character varying])::text[]))),
    CONSTRAINT chk_supplier_type CHECK (((supplier_type)::text = ANY ((ARRAY['Individual'::character varying, 'Business'::character varying])::text[])))
);


ALTER TABLE finance.suppliers OWNER TO postgres;

--
-- TOC entry 363 (class 1259 OID 34675)
-- Name: suppliers_supplier_id_seq; Type: SEQUENCE; Schema: finance; Owner: postgres
--

ALTER TABLE finance.suppliers ALTER COLUMN supplier_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME finance.suppliers_supplier_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 558 (class 1259 OID 37467)
-- Name: vw_accounts_payable_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_accounts_payable_dashboard AS
 WITH payment_summary AS (
         SELECT supplier_payments.supplier_invoice_id,
            sum(
                CASE
                    WHEN ((supplier_payments.payment_status)::text = 'Paid'::text) THEN supplier_payments.payment_amount
                    ELSE (0)::numeric
                END) AS total_paid,
            count(*) FILTER (WHERE ((supplier_payments.payment_status)::text = 'Paid'::text)) AS paid_payment_count,
            count(*) FILTER (WHERE ((supplier_payments.payment_status)::text = 'Pending'::text)) AS pending_payment_count
           FROM finance.supplier_payments
          GROUP BY supplier_payments.supplier_invoice_id
        )
 SELECT si.supplier_invoice_id,
    si.invoice_reference,
    si.supplier_invoice_number,
    s.supplier_name,
    po.purchase_order_reference,
    si.invoice_date,
    si.due_date,
    si.invoice_amount,
    si.verification_status,
    COALESCE(ps.total_paid, (0)::numeric) AS total_paid,
    (si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) AS outstanding_balance,
    COALESCE(ps.paid_payment_count, (0)::bigint) AS paid_payment_count,
    COALESCE(ps.pending_payment_count, (0)::bigint) AS pending_payment_count,
        CASE
            WHEN ((si.verification_status)::text <> 'Verified'::text) THEN 'NOT VERIFIED'::text
            WHEN ((si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) <= (0)::numeric) THEN 'PAID'::text
            WHEN (COALESCE(ps.total_paid, (0)::numeric) > (0)::numeric) THEN 'PARTIALLY PAID'::text
            ELSE 'UNPAID'::text
        END AS payment_status,
        CASE
            WHEN ((si.invoice_amount - COALESCE(ps.total_paid, (0)::numeric)) <= (0)::numeric) THEN 'SETTLED'::text
            WHEN (si.due_date < CURRENT_DATE) THEN 'OVERDUE'::text
            ELSE 'NOT YET DUE'::text
        END AS due_status,
    s.supplier_id
   FROM (((finance.supplier_invoices si
     JOIN finance.suppliers s ON ((s.supplier_id = si.supplier_id)))
     JOIN finance.purchase_orders po ON ((po.purchase_order_id = si.purchase_order_id)))
     LEFT JOIN payment_summary ps ON ((ps.supplier_invoice_id = si.supplier_invoice_id)));


ALTER VIEW finance.vw_accounts_payable_dashboard OWNER TO postgres;

--
-- TOC entry 561 (class 1259 OID 37484)
-- Name: vw_accounts_payable_aging; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_accounts_payable_aging AS
 SELECT supplier_invoice_id,
    invoice_reference,
    supplier_name,
    invoice_date,
    due_date,
    invoice_amount,
    total_paid,
    outstanding_balance,
    (CURRENT_DATE - due_date) AS days_past_due,
        CASE
            WHEN (outstanding_balance <= (0)::numeric) THEN 'SETTLED'::text
            WHEN (due_date >= CURRENT_DATE) THEN 'CURRENT'::text
            WHEN (((CURRENT_DATE - due_date) >= 1) AND ((CURRENT_DATE - due_date) <= 30)) THEN '1-30 DAYS'::text
            WHEN (((CURRENT_DATE - due_date) >= 31) AND ((CURRENT_DATE - due_date) <= 60)) THEN '31-60 DAYS'::text
            WHEN (((CURRENT_DATE - due_date) >= 61) AND ((CURRENT_DATE - due_date) <= 90)) THEN '61-90 DAYS'::text
            ELSE 'OVER 90 DAYS'::text
        END AS aging_category
   FROM finance.vw_accounts_payable_dashboard
  WHERE (outstanding_balance > (0)::numeric);


ALTER VIEW finance.vw_accounts_payable_aging OWNER TO postgres;

--
-- TOC entry 562 (class 1259 OID 37489)
-- Name: vw_accounts_payable_aging_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_accounts_payable_aging_summary AS
 SELECT count(*) AS outstanding_invoice_count,
    COALESCE(sum(outstanding_balance), (0)::numeric) AS total_outstanding,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = 'CURRENT'::text)), (0)::numeric) AS current_amount,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '1-30 DAYS'::text)), (0)::numeric) AS overdue_1_30_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '31-60 DAYS'::text)), (0)::numeric) AS overdue_31_60_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = '61-90 DAYS'::text)), (0)::numeric) AS overdue_61_90_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (aging_category = 'OVER 90 DAYS'::text)), (0)::numeric) AS overdue_over_90_days
   FROM finance.vw_accounts_payable_aging;


ALTER VIEW finance.vw_accounts_payable_aging_summary OWNER TO postgres;

--
-- TOC entry 559 (class 1259 OID 37472)
-- Name: vw_accounts_payable_management_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_accounts_payable_management_summary AS
 SELECT count(*) AS total_invoices,
    sum(invoice_amount) AS total_invoice_value,
    sum(total_paid) AS total_paid,
    sum(outstanding_balance) AS total_outstanding,
    count(*) FILTER (WHERE (payment_status = 'PAID'::text)) AS fully_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'PARTIALLY PAID'::text)) AS partially_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'UNPAID'::text)) AS unpaid_invoices,
    count(*) FILTER (WHERE ((due_status = 'OVERDUE'::text) AND (outstanding_balance > (0)::numeric))) AS overdue_invoices,
    sum(outstanding_balance) FILTER (WHERE (due_status = 'OVERDUE'::text)) AS overdue_amount,
    round(((sum(total_paid) * 100.0) / NULLIF(sum(invoice_amount), (0)::numeric)), 2) AS payment_completion_rate
   FROM finance.vw_accounts_payable_dashboard;


ALTER VIEW finance.vw_accounts_payable_management_summary OWNER TO postgres;

--
-- TOC entry 580 (class 1259 OID 37686)
-- Name: vw_bank_reconciliation_management_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_management_dashboard AS
 SELECT statement_reference,
    bank_account_reference,
    count(*) AS total_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    sum(transaction_amount) FILTER (WHERE ((transaction_type)::text = 'Debit'::text)) AS total_debits,
    sum(transaction_amount) FILTER (WHERE ((transaction_type)::text = 'Credit'::text)) AS total_credits,
    sum(
        CASE
            WHEN ((transaction_type)::text = 'Debit'::text) THEN transaction_amount
            ELSE (- transaction_amount)
        END) AS net_bank_movement,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS total_matched_value,
    count(*) FILTER (WHERE (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_matches brm
          WHERE (brm.bank_transaction_id = bank_statement_transactions.bank_transaction_id)))) AS erp_payment_matches,
    count(*) FILTER (WHERE (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_exceptions bre
          WHERE (((bre.bank_transaction_id = bank_statement_transactions.bank_transaction_id) OR (bre.related_bank_transaction_id = bank_statement_transactions.bank_transaction_id)) AND ((bre.investigation_status)::text = 'Resolved'::text))))) AS resolved_exception_transactions
   FROM finance.bank_statement_transactions
  GROUP BY statement_reference, bank_account_reference;


ALTER VIEW finance.vw_bank_reconciliation_management_dashboard OWNER TO postgres;

--
-- TOC entry 592 (class 1259 OID 37832)
-- Name: vw_bank_reconciliation_audit_management; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_audit_management AS
 SELECT bsc.statement_reference,
    bsc.bank_account_reference,
    bsc.closure_status,
    dashboard.total_transactions,
    dashboard.matched_transactions,
    dashboard.discrepancy_transactions,
    dashboard.unmatched_transactions,
    dashboard.erp_payment_matches,
    dashboard.resolved_exception_transactions,
    ( SELECT count(*) AS count
           FROM finance.bank_statement_reopenings br
          WHERE (((br.statement_reference)::text = (bsc.statement_reference)::text) AND ((br.approval_status)::text = 'Approved'::text))) AS approved_reopening_requests,
    ( SELECT count(*) AS count
           FROM (finance.bank_transaction_corrections bc
             JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bc.bank_transaction_id)))
          WHERE (((bst.statement_reference)::text = (bsc.statement_reference)::text) AND ((bc.approval_status)::text = 'Approved'::text))) AS approved_transaction_corrections,
    (( SELECT count(*) AS count
           FROM finance.bank_statement_closure_cycles bcc
          WHERE (bcc.closure_id = bsc.closure_id)) + 1) AS total_closure_cycles,
    bsc.closed_at AS original_closure_date
   FROM (finance.bank_statement_closures bsc
     JOIN finance.vw_bank_reconciliation_management_dashboard dashboard ON ((((dashboard.statement_reference)::text = (bsc.statement_reference)::text) AND ((dashboard.bank_account_reference)::text = (bsc.bank_account_reference)::text))));


ALTER VIEW finance.vw_bank_reconciliation_audit_management OWNER TO postgres;

--
-- TOC entry 598 (class 1259 OID 37891)
-- Name: vw_bank_reconciliation_control_exceptions; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_control_exceptions AS
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'BANK STATUS WITHOUT ACTIVE FORMAL MATCH'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((bst.reconciliation_status)::text = 'Matched'::text) AND ((m.reconciliation_match_id IS NULL) OR ((m.matching_status)::text <> 'Matched'::text)) AND (NOT (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_exceptions e
          WHERE (((e.investigation_status)::text = 'Resolved'::text) AND ((e.bank_transaction_id = bst.bank_transaction_id) OR (e.related_bank_transaction_id = bst.bank_transaction_id)))))))
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'ACTIVE FORMAL MATCH WITH INCONSISTENT BANK STATUS'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((m.matching_status)::text = 'Matched'::text) AND ((bst.reconciliation_status)::text <> 'Matched'::text))
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'RELEASED MATCH AWAITING REMATCH'::text AS exception_type
   FROM (finance.bank_statement_transactions bst
     JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE ((m.matching_status)::text = 'Reversed'::text)
UNION ALL
 SELECT bst.statement_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_status,
    m.matching_status AS formal_match_status,
    'APPROVED CORRECTION AWAITING RECONCILIATION'::text AS exception_type
   FROM ((finance.bank_transaction_corrections bc
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bc.bank_transaction_id)))
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
  WHERE (((bc.approval_status)::text = 'Approved'::text) AND (((m.matching_status)::text IS DISTINCT FROM 'Matched'::text) OR ((bst.reconciliation_status)::text <> 'Matched'::text)) AND (NOT (EXISTS ( SELECT 1
           FROM finance.bank_reconciliation_exceptions e
          WHERE (((e.investigation_status)::text = 'Resolved'::text) AND ((e.bank_transaction_id = bst.bank_transaction_id) OR (e.related_bank_transaction_id = bst.bank_transaction_id)))))));


ALTER VIEW finance.vw_bank_reconciliation_control_exceptions OWNER TO postgres;

--
-- TOC entry 596 (class 1259 OID 37880)
-- Name: vw_bank_reconciliation_control_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_control_summary AS
 WITH match_summary AS (
         SELECT bank_reconciliation_matches.bank_transaction_id,
            count(*) FILTER (WHERE ((bank_reconciliation_matches.matching_status)::text = 'Matched'::text)) AS active_formal_matches
           FROM finance.bank_reconciliation_matches
          GROUP BY bank_reconciliation_matches.bank_transaction_id
        ), correction_summary AS (
         SELECT bank_transaction_corrections.bank_transaction_id,
            count(*) FILTER (WHERE ((bank_transaction_corrections.approval_status)::text = 'Approved'::text)) AS approved_corrections
           FROM finance.bank_transaction_corrections
          GROUP BY bank_transaction_corrections.bank_transaction_id
        ), history_summary AS (
         SELECT bank_reconciliation_match_history.bank_transaction_id,
            count(*) AS recorded_match_history_events,
            count(*) FILTER (WHERE ((bank_reconciliation_match_history.history_action)::text = 'Released for Correction'::text)) AS released_formal_matches
           FROM finance.bank_reconciliation_match_history
          GROUP BY bank_reconciliation_match_history.bank_transaction_id
        )
 SELECT bst.statement_reference,
    bst.bank_account_reference,
    count(*) AS total_bank_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    count(*) FILTER (WHERE ((bst.reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    (COALESCE(sum(ms.active_formal_matches), (0)::numeric))::bigint AS active_formal_matches,
    (COALESCE(sum(hs.released_formal_matches), (0)::numeric))::bigint AS released_formal_matches,
    (COALESCE(sum(cs.approved_corrections), (0)::numeric))::bigint AS approved_corrections,
    (COALESCE(sum(hs.recorded_match_history_events), (0)::numeric))::bigint AS recorded_match_history_events,
    sum(bst.transaction_amount) FILTER (WHERE ((bst.transaction_type)::text = 'Debit'::text)) AS total_bank_debits,
    sum(bst.transaction_amount) FILTER (WHERE ((bst.transaction_type)::text = 'Credit'::text)) AS total_bank_credits,
    sum(
        CASE
            WHEN ((bst.transaction_type)::text = 'Debit'::text) THEN bst.transaction_amount
            ELSE (- bst.transaction_amount)
        END) AS net_bank_movement
   FROM (((finance.bank_statement_transactions bst
     LEFT JOIN match_summary ms ON ((ms.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN correction_summary cs ON ((cs.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN history_summary hs ON ((hs.bank_transaction_id = bst.bank_transaction_id)))
  GROUP BY bst.statement_reference, bst.bank_account_reference;


ALTER VIEW finance.vw_bank_reconciliation_control_summary OWNER TO postgres;

--
-- TOC entry 579 (class 1259 OID 37681)
-- Name: vw_bank_reconciliation_detail; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_detail AS
 SELECT bst.bank_transaction_id,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_date,
    bst.transaction_type,
    bst.transaction_amount,
    bst.reconciliation_status,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_status AS erp_payment_status,
    brm.reconciliation_match_id,
    brm.matching_status AS payment_matching_status,
    brm.matched_amount,
    bre.exception_reference,
    bre.investigation_status AS exception_status,
        CASE
            WHEN (brm.reconciliation_match_id IS NOT NULL) THEN 'ERP PAYMENT MATCHED'::text
            WHEN (bre.exception_id IS NOT NULL) THEN 'EXCEPTION TRACKED'::text
            ELSE 'REVIEW REQUIRED'::text
        END AS reconciliation_result
   FROM (((finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches brm ON ((brm.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN finance.supplier_payments sp ON ((sp.supplier_payment_id = brm.supplier_payment_id)))
     LEFT JOIN finance.bank_reconciliation_exceptions bre ON (((bre.bank_transaction_id = bst.bank_transaction_id) OR (bre.related_bank_transaction_id = bst.bank_transaction_id))));


ALTER VIEW finance.vw_bank_reconciliation_detail OWNER TO postgres;

--
-- TOC entry 576 (class 1259 OID 37644)
-- Name: vw_bank_reconciliation_exception_register; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_exception_register AS
 SELECT bre.exception_id,
    bre.exception_reference,
    bre.exception_type,
    bre.exception_description,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_amount AS bank_amount,
    bst.transaction_date,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_status AS erp_payment_status,
    returned.transaction_reference AS return_bank_reference,
    returned.transaction_amount AS returned_amount,
    returned.reconciliation_status AS return_reconciliation_status,
    bre.investigation_status,
    bre.investigation_notes,
    bre.resolution_action,
    concat(assigned.first_name, ' ', assigned.last_name) AS assigned_officer,
    concat(resolver.first_name, ' ', resolver.last_name) AS resolved_by_officer,
    bre.created_at,
    bre.resolved_at
   FROM (((((finance.bank_reconciliation_exceptions bre
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bre.bank_transaction_id)))
     LEFT JOIN finance.supplier_payments sp ON (((sp.payment_reference)::text = ('SPAY-'::text || replace((bst.transaction_reference)::text, 'BANK-TRF-'::text, 'DEMO-'::text)))))
     LEFT JOIN finance.bank_statement_transactions returned ON ((returned.bank_transaction_id = bre.related_bank_transaction_id)))
     LEFT JOIN core.employees assigned ON ((assigned.employee_id = bre.assigned_to)))
     LEFT JOIN core.employees resolver ON ((resolver.employee_id = bre.resolved_by)));


ALTER VIEW finance.vw_bank_reconciliation_exception_register OWNER TO postgres;

--
-- TOC entry 597 (class 1259 OID 37886)
-- Name: vw_bank_reconciliation_readiness; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_readiness AS
 SELECT d.statement_reference,
    d.bank_account_reference,
    d.total_bank_transactions,
    d.matched_transactions,
    d.unmatched_transactions,
    d.discrepancy_transactions,
    d.active_formal_matches,
    d.released_formal_matches,
    d.approved_corrections,
    d.recorded_match_history_events,
    d.total_bank_debits,
    d.total_bank_credits,
    d.net_bank_movement,
        CASE
            WHEN (d.total_bank_transactions = 0) THEN 'EMPTY STATEMENT'::text
            WHEN (d.unmatched_transactions > 0) THEN 'UNMATCHED TRANSACTIONS'::text
            WHEN (d.discrepancy_transactions > 0) THEN 'DISCREPANCIES REQUIRE REVIEW'::text
            WHEN (d.matched_transactions = d.total_bank_transactions) THEN 'READY FOR CLOSURE'::text
            ELSE 'REVIEW REQUIRED'::text
        END AS reconciliation_readiness,
        CASE
            WHEN ((bsc.closure_status)::text = 'Closed'::text) THEN 'CLOSED'::text
            WHEN ((bsc.closure_status)::text = 'Reopened'::text) THEN 'REOPENED'::text
            ELSE 'NOT YET CLOSED'::text
        END AS statement_closure_status
   FROM (finance.vw_bank_reconciliation_control_summary d
     LEFT JOIN finance.bank_statement_closures bsc ON ((((bsc.statement_reference)::text = (d.statement_reference)::text) AND ((bsc.bank_account_reference)::text = (d.bank_account_reference)::text))));


ALTER VIEW finance.vw_bank_reconciliation_readiness OWNER TO postgres;

--
-- TOC entry 599 (class 1259 OID 37896)
-- Name: vw_bank_reconciliation_financial_control_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_financial_control_dashboard AS
 SELECT count(*) AS total_statements,
    count(*) FILTER (WHERE (statement_closure_status = 'CLOSED'::text)) AS closed_statements,
    count(*) FILTER (WHERE (statement_closure_status = 'REOPENED'::text)) AS reopened_statements,
    sum(total_bank_transactions) AS total_bank_transactions,
    sum(matched_transactions) AS matched_transactions,
    sum(unmatched_transactions) AS unmatched_transactions,
    sum(discrepancy_transactions) AS discrepancy_transactions,
    sum(active_formal_matches) AS active_formal_matches,
    sum(released_formal_matches) AS released_formal_matches,
    sum(approved_corrections) AS approved_corrections,
    sum(recorded_match_history_events) AS match_history_events,
    COALESCE(( SELECT count(*) AS count
           FROM finance.vw_bank_reconciliation_control_exceptions), (0)::bigint) AS outstanding_control_exceptions,
    sum(total_bank_debits) AS total_bank_debits,
    sum(total_bank_credits) AS total_bank_credits,
    sum(net_bank_movement) AS net_bank_movement
   FROM finance.vw_bank_reconciliation_readiness;


ALTER VIEW finance.vw_bank_reconciliation_financial_control_dashboard OWNER TO postgres;

--
-- TOC entry 595 (class 1259 OID 37875)
-- Name: vw_bank_reconciliation_lifecycle_audit; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_lifecycle_audit AS
 SELECT bst.statement_reference,
    bst.bank_account_reference,
    bst.bank_transaction_id,
    bst.transaction_reference,
    bst.transaction_date,
    bst.transaction_type,
    bst.transaction_amount,
    bst.reconciliation_status AS bank_reconciliation_status,
    m.reconciliation_match_id,
    m.supplier_payment_id,
    m.matched_amount,
    m.matching_status AS active_match_status,
    concat_ws(' '::text, active_officer.first_name, active_officer.last_name) AS active_matching_officer,
    m.matched_at AS active_match_date,
    m.matching_notes AS active_match_notes,
    h.match_history_id,
    h.history_action,
    h.matching_status AS historical_match_status,
    concat_ws(' '::text, original_officer.first_name, original_officer.last_name) AS original_matching_officer,
    concat_ws(' '::text, action_officer.first_name, action_officer.last_name) AS history_action_officer,
    h.action_reason,
    h.action_at AS history_action_date,
    bc.correction_reference,
    bc.approval_status AS correction_approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS correction_requested_by,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS correction_approved_by,
    bc.correction_reason,
    bc.approval_notes,
    bc.approved_at AS correction_approval_date
   FROM ((((((((finance.bank_statement_transactions bst
     LEFT JOIN finance.bank_reconciliation_matches m ON ((m.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN finance.bank_reconciliation_match_history h ON ((h.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN core.employees active_officer ON ((active_officer.employee_id = m.matched_by)))
     LEFT JOIN core.employees original_officer ON ((original_officer.employee_id = h.originally_matched_by)))
     LEFT JOIN core.employees action_officer ON ((action_officer.employee_id = h.action_by)))
     LEFT JOIN finance.bank_transaction_corrections bc ON ((bc.bank_transaction_id = bst.bank_transaction_id)))
     LEFT JOIN core.employees requester ON ((requester.employee_id = bc.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = bc.approved_by)));


ALTER VIEW finance.vw_bank_reconciliation_lifecycle_audit OWNER TO postgres;

--
-- TOC entry 573 (class 1259 OID 37599)
-- Name: vw_bank_reconciliation_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_reconciliation_summary AS
 SELECT statement_reference,
    bank_account_reference,
    count(*) AS total_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_transactions,
    count(*) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_transactions,
    sum(transaction_amount) AS total_statement_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Matched'::text)) AS matched_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Unmatched'::text)) AS unmatched_amount,
    sum(transaction_amount) FILTER (WHERE ((reconciliation_status)::text = 'Discrepancy'::text)) AS discrepancy_amount
   FROM finance.bank_statement_transactions
  GROUP BY statement_reference, bank_account_reference;


ALTER VIEW finance.vw_bank_reconciliation_summary OWNER TO postgres;

--
-- TOC entry 589 (class 1259 OID 37817)
-- Name: vw_bank_statement_closure_audit_history; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_statement_closure_audit_history AS
 SELECT bsc.closure_id,
    bsc.statement_reference,
    bsc.bank_account_reference,
    1 AS closure_cycle,
    'Original Closure'::text AS closure_event,
    bsc.closure_status AS current_statement_status,
    bsc.total_transactions,
    bsc.matched_transactions,
    bsc.discrepancy_transactions,
    bsc.unmatched_transactions,
    bsc.total_debits,
    bsc.total_credits,
    bsc.net_bank_movement,
    concat_ws(' '::text, e.first_name, e.last_name) AS closed_by_employee,
    bsc.closure_notes,
    bsc.closed_at
   FROM (finance.bank_statement_closures bsc
     JOIN core.employees e ON ((e.employee_id = bsc.closed_by)))
UNION ALL
 SELECT bsc.closure_id,
    bsc.statement_reference,
    bsc.bank_account_reference,
    bcc.cycle_number AS closure_cycle,
    'Reclosure'::text AS closure_event,
    bsc.closure_status AS current_statement_status,
    bcc.total_transactions,
    bcc.matched_transactions,
    bcc.discrepancy_transactions,
    bcc.unmatched_transactions,
    bcc.total_debits,
    bcc.total_credits,
    bcc.net_bank_movement,
    concat_ws(' '::text, e.first_name, e.last_name) AS closed_by_employee,
    bcc.closure_notes,
    bcc.closed_at
   FROM ((finance.bank_statement_closure_cycles bcc
     JOIN finance.bank_statement_closures bsc ON ((bsc.closure_id = bcc.closure_id)))
     JOIN core.employees e ON ((e.employee_id = bcc.closed_by)));


ALTER VIEW finance.vw_bank_statement_closure_audit_history OWNER TO postgres;

--
-- TOC entry 590 (class 1259 OID 37822)
-- Name: vw_bank_statement_reopening_audit; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_statement_reopening_audit AS
 SELECT br.reopening_id,
    br.statement_reference,
    br.reopening_reason,
    br.approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS requested_by_employee,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS approved_by_employee,
    br.approval_notes,
    br.requested_at,
    br.approved_at,
    bsc.closure_status AS current_statement_status
   FROM (((finance.bank_statement_reopenings br
     JOIN core.employees requester ON ((requester.employee_id = br.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = br.approved_by)))
     JOIN finance.bank_statement_closures bsc ON (((bsc.statement_reference)::text = (br.statement_reference)::text)));


ALTER VIEW finance.vw_bank_statement_reopening_audit OWNER TO postgres;

--
-- TOC entry 591 (class 1259 OID 37827)
-- Name: vw_bank_transaction_correction_audit; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_bank_transaction_correction_audit AS
 SELECT bc.correction_id,
    bc.correction_reference,
    bst.statement_reference,
    bst.transaction_reference AS current_transaction_reference,
    bc.correction_reason,
    bc.original_transaction_reference,
    bc.proposed_transaction_reference,
    bc.original_transaction_date,
    bc.proposed_transaction_date,
    bc.original_transaction_amount,
    bc.proposed_transaction_amount,
    bc.original_transaction_description,
    bc.proposed_transaction_description,
    bc.approval_status,
    concat_ws(' '::text, requester.first_name, requester.last_name) AS requested_by_employee,
    concat_ws(' '::text, approver.first_name, approver.last_name) AS approved_by_employee,
    bc.approval_notes,
    bc.requested_at,
    bc.approved_at,
    bst.reconciliation_status AS current_reconciliation_status
   FROM (((finance.bank_transaction_corrections bc
     JOIN finance.bank_statement_transactions bst ON ((bst.bank_transaction_id = bc.bank_transaction_id)))
     JOIN core.employees requester ON ((requester.employee_id = bc.requested_by)))
     LEFT JOIN core.employees approver ON ((approver.employee_id = bc.approved_by)));


ALTER VIEW finance.vw_bank_transaction_correction_audit OWNER TO postgres;

--
-- TOC entry 238 (class 1259 OID 32946)
-- Name: customers; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customers (
    customer_id integer NOT NULL,
    customer_name character varying(150) NOT NULL,
    customer_type character varying(20) DEFAULT 'Individual'::character varying NOT NULL,
    email character varying(150),
    customer_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    updated_by integer,
    CONSTRAINT chk_customer_name CHECK ((length(TRIM(BOTH FROM customer_name)) > 0)),
    CONSTRAINT chk_customer_status CHECK (((customer_status)::text = ANY ((ARRAY['Active'::character varying, 'Inactive'::character varying])::text[]))),
    CONSTRAINT chk_customer_type CHECK (((customer_type)::text = ANY ((ARRAY['Individual'::character varying, 'Business'::character varying])::text[])))
);


ALTER TABLE sales.customers OWNER TO postgres;

--
-- TOC entry 541 (class 1259 OID 37184)
-- Name: vw_customer_collection_report; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_customer_collection_report AS
 WITH payment_summary AS (
         SELECT customer_payments.invoice_id,
            sum(customer_payments.payment_amount) FILTER (WHERE ((customer_payments.payment_status)::text = 'Verified'::text)) AS verified_amount,
            sum(customer_payments.payment_amount) FILTER (WHERE ((customer_payments.payment_status)::text = 'Rejected'::text)) AS rejected_amount
           FROM finance.customer_payments
          GROUP BY customer_payments.invoice_id
        )
 SELECT ci.invoice_id,
    ci.invoice_reference,
    ci.order_id,
    c.customer_name,
    ci.invoice_date,
    ci.due_date,
    ci.invoice_amount,
    ci.currency_code,
    COALESCE(ps.verified_amount, (0)::numeric) AS amount_collected,
    COALESCE(ps.rejected_amount, (0)::numeric) AS rejected_payments,
    (ci.invoice_amount - COALESCE(ps.verified_amount, (0)::numeric)) AS outstanding_balance,
    ci.invoice_status
   FROM ((finance.customer_invoices ci
     JOIN sales.customers c ON ((c.customer_id = ci.customer_id)))
     LEFT JOIN payment_summary ps ON ((ps.invoice_id = ci.invoice_id)));


ALTER VIEW finance.vw_customer_collection_report OWNER TO postgres;

--
-- TOC entry 458 (class 1259 OID 36007)
-- Name: goods_receipt_items; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.goods_receipt_items (
    goods_receipt_item_id integer NOT NULL,
    goods_receipt_id integer NOT NULL,
    purchase_order_item_id integer NOT NULL,
    item_id integer NOT NULL,
    ordered_quantity numeric(15,3) NOT NULL,
    received_quantity numeric(15,3) NOT NULL,
    accepted_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    rejected_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    unit_id integer NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_goods_receipt_item_quantities CHECK (((ordered_quantity > (0)::numeric) AND (received_quantity >= (0)::numeric) AND (accepted_quantity >= (0)::numeric) AND (rejected_quantity >= (0)::numeric) AND ((accepted_quantity + rejected_quantity) <= received_quantity)))
);


ALTER TABLE inventory.goods_receipt_items OWNER TO postgres;

--
-- TOC entry 456 (class 1259 OID 35976)
-- Name: goods_receipts; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.goods_receipts (
    goods_receipt_id integer NOT NULL,
    receipt_reference character varying(50) NOT NULL,
    purchase_order_id integer NOT NULL,
    supplier_id integer NOT NULL,
    receipt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    delivery_note_number character varying(100),
    received_by integer NOT NULL,
    inspection_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    receipt_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    posting_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    posted_at timestamp with time zone,
    CONSTRAINT chk_goods_receipt_inspection CHECK (((inspection_status)::text = ANY ((ARRAY['Pending'::character varying, 'Passed'::character varying, 'Failed'::character varying, 'Partially Passed'::character varying])::text[]))),
    CONSTRAINT chk_goods_receipt_posting_status CHECK (((posting_status)::text = ANY ((ARRAY['Pending'::character varying, 'Posted'::character varying])::text[]))),
    CONSTRAINT chk_goods_receipt_status CHECK (((receipt_status)::text = ANY ((ARRAY['Draft'::character varying, 'Received'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.goods_receipts OWNER TO postgres;

--
-- TOC entry 551 (class 1259 OID 37430)
-- Name: vw_procurement_performance; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_procurement_performance AS
 WITH receipt_summary AS (
         SELECT gr.purchase_order_id,
            count(DISTINCT gr.goods_receipt_id) AS receipt_count,
            sum(gri.received_quantity) AS total_received,
            sum(gri.accepted_quantity) AS total_accepted,
            sum(gri.rejected_quantity) AS total_rejected
           FROM (inventory.goods_receipts gr
             JOIN inventory.goods_receipt_items gri ON ((gri.goods_receipt_id = gr.goods_receipt_id)))
          WHERE ((gr.posting_status)::text = 'Posted'::text)
          GROUP BY gr.purchase_order_id
        ), order_summary AS (
         SELECT purchase_order_items.purchase_order_id,
            count(*) AS item_count,
            sum(purchase_order_items.ordered_quantity) AS total_ordered
           FROM finance.purchase_order_items
          GROUP BY purchase_order_items.purchase_order_id
        )
 SELECT po.purchase_order_id,
    po.purchase_order_reference,
    s.supplier_name,
    po.purchase_order_status,
    po.order_date,
    po.expected_delivery_date,
    po.order_total,
    COALESCE(os.item_count, (0)::bigint) AS item_count,
    COALESCE(os.total_ordered, (0)::numeric) AS total_ordered,
    COALESCE(rs.receipt_count, (0)::bigint) AS receipt_count,
    COALESCE(rs.total_received, (0)::numeric) AS total_received,
    COALESCE(rs.total_accepted, (0)::numeric) AS total_accepted,
    COALESCE(rs.total_rejected, (0)::numeric) AS total_rejected,
        CASE
            WHEN (os.purchase_order_id IS NULL) THEN 'MISSING ORDER LINES'::text
            WHEN (COALESCE(rs.total_received, (0)::numeric) = (0)::numeric) THEN 'NOT RECEIVED'::text
            WHEN (rs.total_received < os.total_ordered) THEN 'PARTIALLY RECEIVED'::text
            ELSE 'FULLY RECEIVED'::text
        END AS delivery_status,
    po.supplier_id
   FROM (((finance.purchase_orders po
     JOIN finance.suppliers s ON ((s.supplier_id = po.supplier_id)))
     LEFT JOIN order_summary os ON ((os.purchase_order_id = po.purchase_order_id)))
     LEFT JOIN receipt_summary rs ON ((rs.purchase_order_id = po.purchase_order_id)));


ALTER VIEW finance.vw_procurement_performance OWNER TO postgres;

--
-- TOC entry 554 (class 1259 OID 37445)
-- Name: vw_procurement_dashboard_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_procurement_dashboard_summary AS
 SELECT count(*) AS total_purchase_orders,
    sum(order_total) AS total_procurement_value,
    count(*) FILTER (WHERE ((purchase_order_status)::text = 'Approved'::text)) AS approved_orders,
    count(*) FILTER (WHERE (delivery_status = 'FULLY RECEIVED'::text)) AS fully_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'PARTIALLY RECEIVED'::text)) AS partially_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'NOT RECEIVED'::text)) AS not_received_orders,
    count(*) FILTER (WHERE (delivery_status = 'MISSING ORDER LINES'::text)) AS orders_missing_lines,
    sum(total_rejected) AS total_rejected_quantity
   FROM finance.vw_procurement_performance;


ALTER VIEW finance.vw_procurement_dashboard_summary OWNER TO postgres;

--
-- TOC entry 553 (class 1259 OID 37440)
-- Name: vw_supplier_delivery_performance; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_delivery_performance AS
 SELECT s.supplier_id,
    s.supplier_name,
    count(DISTINCT po.purchase_order_id) AS orders_received,
    count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date <= po.expected_delivery_date)) AS on_time_orders,
    count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date > po.expected_delivery_date)) AS late_orders,
    round((((count(DISTINCT po.purchase_order_id) FILTER (WHERE ((gr.receipt_date)::date <= po.expected_delivery_date)))::numeric * 100.0) / (NULLIF(count(DISTINCT po.purchase_order_id), 0))::numeric), 2) AS on_time_delivery_rate
   FROM ((finance.purchase_orders po
     JOIN finance.suppliers s ON ((s.supplier_id = po.supplier_id)))
     JOIN inventory.goods_receipts gr ON ((gr.purchase_order_id = po.purchase_order_id)))
  WHERE ((gr.posting_status)::text = 'Posted'::text)
  GROUP BY s.supplier_id, s.supplier_name;


ALTER VIEW finance.vw_supplier_delivery_performance OWNER TO postgres;

--
-- TOC entry 555 (class 1259 OID 37450)
-- Name: vw_supplier_performance_v2; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_performance_v2 AS
 SELECT supplier_id,
    supplier_name,
    count(*) AS purchase_order_count,
    sum(order_total) AS total_purchase_value,
    sum(total_ordered) AS total_ordered,
    sum(total_received) AS total_received,
    sum(total_accepted) AS total_accepted,
    sum(total_rejected) AS total_rejected,
    round(((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)), 2) AS acceptance_rate,
        CASE
            WHEN (sum(total_received) = (0)::numeric) THEN 'NO DELIVERY HISTORY'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (99)::numeric) THEN 'EXCELLENT'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (97)::numeric) THEN 'GOOD'::text
            ELSE 'NEEDS IMPROVEMENT'::text
        END AS supplier_quality_rating
   FROM finance.vw_procurement_performance p
  WHERE (delivery_status = 'FULLY RECEIVED'::text)
  GROUP BY supplier_id, supplier_name;


ALTER VIEW finance.vw_supplier_performance_v2 OWNER TO postgres;

--
-- TOC entry 556 (class 1259 OID 37457)
-- Name: vw_supplier_management_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_management_dashboard AS
 SELECT q.supplier_id,
    q.supplier_name,
    q.purchase_order_count,
    q.total_purchase_value,
    q.total_ordered,
    q.total_received,
    q.total_accepted,
    q.total_rejected,
    q.acceptance_rate,
    q.supplier_quality_rating,
    COALESCE(d.orders_received, (0)::bigint) AS orders_received,
    COALESCE(d.on_time_orders, (0)::bigint) AS on_time_orders,
    COALESCE(d.late_orders, (0)::bigint) AS late_orders,
    d.on_time_delivery_rate
   FROM (finance.vw_supplier_performance_v2 q
     LEFT JOIN finance.vw_supplier_delivery_performance d ON ((d.supplier_id = q.supplier_id)));


ALTER VIEW finance.vw_supplier_management_dashboard OWNER TO postgres;

--
-- TOC entry 557 (class 1259 OID 37462)
-- Name: vw_procurement_management_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_procurement_management_dashboard AS
 SELECT total_purchase_orders,
    total_procurement_value,
    approved_orders,
    fully_received_orders,
    partially_received_orders,
    not_received_orders,
    orders_missing_lines,
    total_rejected_quantity,
    ( SELECT count(*) AS count
           FROM finance.vw_supplier_management_dashboard) AS suppliers_with_delivery_history,
    ( SELECT round(avg(vw_supplier_management_dashboard.acceptance_rate), 2) AS round
           FROM finance.vw_supplier_management_dashboard) AS average_supplier_acceptance_rate,
    ( SELECT round(avg(vw_supplier_management_dashboard.on_time_delivery_rate), 2) AS round
           FROM finance.vw_supplier_management_dashboard
          WHERE (vw_supplier_management_dashboard.on_time_delivery_rate IS NOT NULL)) AS average_on_time_delivery_rate
   FROM finance.vw_procurement_dashboard_summary s;


ALTER VIEW finance.vw_procurement_management_dashboard OWNER TO postgres;

--
-- TOC entry 563 (class 1259 OID 37493)
-- Name: vw_supplier_payment_planning; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_payment_planning AS
 SELECT supplier_invoice_id,
    invoice_reference,
    supplier_name,
    invoice_amount,
    total_paid,
    outstanding_balance,
    due_date,
    (due_date - CURRENT_DATE) AS days_until_due,
        CASE
            WHEN (due_date < CURRENT_DATE) THEN 'OVERDUE'::text
            WHEN (due_date = CURRENT_DATE) THEN 'DUE TODAY'::text
            WHEN (due_date <= (CURRENT_DATE + 7)) THEN 'DUE SOON'::text
            WHEN (due_date <= (CURRENT_DATE + 30)) THEN 'UPCOMING'::text
            ELSE 'FUTURE'::text
        END AS payment_priority
   FROM finance.vw_accounts_payable_dashboard
  WHERE (outstanding_balance > (0)::numeric);


ALTER VIEW finance.vw_supplier_payment_planning OWNER TO postgres;

--
-- TOC entry 564 (class 1259 OID 37498)
-- Name: vw_supplier_cash_requirements_forecast; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_cash_requirements_forecast AS
 SELECT COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 7))), (0)::numeric) AS required_within_7_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 14))), (0)::numeric) AS required_within_14_days,
    COALESCE(sum(outstanding_balance) FILTER (WHERE (due_date <= (CURRENT_DATE + 30))), (0)::numeric) AS required_within_30_days,
    COALESCE(sum(outstanding_balance), (0)::numeric) AS total_outstanding_supplier_liabilities
   FROM finance.vw_supplier_payment_planning;


ALTER VIEW finance.vw_supplier_cash_requirements_forecast OWNER TO postgres;

--
-- TOC entry 565 (class 1259 OID 37502)
-- Name: vw_finance_management_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_finance_management_dashboard AS
 SELECT p.total_purchase_orders,
    p.total_procurement_value,
    a.total_invoices,
    a.total_invoice_value,
    a.total_paid,
    a.total_outstanding,
    a.fully_paid_invoices,
    a.partially_paid_invoices,
    a.unpaid_invoices,
    a.overdue_invoices,
    COALESCE(a.overdue_amount, (0)::numeric) AS overdue_amount,
    a.payment_completion_rate,
    c.required_within_7_days,
    c.required_within_14_days,
    c.required_within_30_days
   FROM ((finance.vw_procurement_management_dashboard p
     CROSS JOIN finance.vw_accounts_payable_management_summary a)
     CROSS JOIN finance.vw_supplier_cash_requirements_forecast c);


ALTER VIEW finance.vw_finance_management_dashboard OWNER TO postgres;

--
-- TOC entry 607 (class 1259 OID 37983)
-- Name: vw_financial_period_bank_reconciliation; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_bank_reconciliation AS
 SELECT fpc.period_closure_id,
    fpc.closure_reference,
    rc.checklist_id,
    rc.control_reference,
    rc.control_name,
    count(DISTINCT r.statement_reference) AS statements_in_period,
    count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness = 'READY FOR CLOSURE'::text)) AS ready_statements,
    count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness <> 'READY FOR CLOSURE'::text)) AS statements_requiring_review,
        CASE
            WHEN (count(DISTINCT r.statement_reference) = 0) THEN 'NO STATEMENTS FOUND'::text
            WHEN (count(DISTINCT r.statement_reference) FILTER (WHERE (r.reconciliation_readiness <> 'READY FOR CLOSURE'::text)) > 0) THEN 'REQUIRES REVIEW'::text
            ELSE 'READY FOR REVIEW'::text
        END AS bank_control_result
   FROM ((finance.financial_period_closures fpc
     JOIN finance.financial_period_reconciliation_checklist rc ON (((rc.period_closure_id = fpc.period_closure_id) AND ((rc.control_reference)::text = 'MEC-001'::text))))
     LEFT JOIN finance.vw_bank_reconciliation_readiness r ON (((r.statement_reference)::text IN ( SELECT DISTINCT bst.statement_reference
           FROM finance.bank_statement_transactions bst
          WHERE ((bst.transaction_date >= fpc.period_start) AND (bst.transaction_date <= fpc.period_end))))))
  GROUP BY fpc.period_closure_id, fpc.closure_reference, rc.checklist_id, rc.control_reference, rc.control_name;


ALTER VIEW finance.vw_financial_period_bank_reconciliation OWNER TO postgres;

--
-- TOC entry 606 (class 1259 OID 37978)
-- Name: vw_financial_period_checklist_progress; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_checklist_progress AS
 SELECT fpc.period_closure_id,
    fpc.closure_reference,
    fpc.period_start,
    fpc.period_end,
    fpc.closure_status,
    count(rc.checklist_id) AS total_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Completed'::text)) AS completed_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Pending'::text)) AS pending_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'In Progress'::text)) AS in_progress_controls,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Requires Attention'::text)) AS attention_required,
    count(*) FILTER (WHERE ((rc.completion_status)::text = 'Not Applicable'::text)) AS not_applicable_controls,
    round(((100.0 * (count(*) FILTER (WHERE ((rc.completion_status)::text = ANY ((ARRAY['Completed'::character varying, 'Not Applicable'::character varying])::text[]))))::numeric) / (NULLIF(count(rc.checklist_id), 0))::numeric), 2) AS completion_percentage
   FROM (finance.financial_period_closures fpc
     LEFT JOIN finance.financial_period_reconciliation_checklist rc ON ((rc.period_closure_id = fpc.period_closure_id)))
  GROUP BY fpc.period_closure_id, fpc.closure_reference, fpc.period_start, fpc.period_end, fpc.closure_status;


ALTER VIEW finance.vw_financial_period_checklist_progress OWNER TO postgres;

--
-- TOC entry 619 (class 1259 OID 38163)
-- Name: vw_financial_period_close_management_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_close_management_dashboard AS
 WITH follow_up_summary AS (
         SELECT financial_period_follow_ups.period_closure_id,
            count(*) AS total_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
            count(*) FILTER (WHERE ((financial_period_follow_ups.follow_up_status)::text = 'Deferred'::text)) AS deferred_follow_ups,
            count(*) FILTER (WHERE (((financial_period_follow_ups.priority)::text = 'Critical'::text) AND ((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding,
            count(*) FILTER (WHERE (((financial_period_follow_ups.priority)::text = 'High'::text) AND ((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding,
            count(*) FILTER (WHERE (((financial_period_follow_ups.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (financial_period_follow_ups.due_date < CURRENT_DATE))) AS overdue_follow_ups
           FROM finance.financial_period_follow_ups
          GROUP BY financial_period_follow_ups.period_closure_id
        )
 SELECT p.period_closure_id,
    p.closure_reference,
    p.period_start,
    p.period_end,
    p.closure_status,
    c.total_controls,
    c.completed_controls,
    c.pending_controls,
    c.in_progress_controls,
    c.attention_required,
    c.not_applicable_controls,
    c.completion_percentage,
    COALESCE(f.total_follow_ups, (0)::bigint) AS total_follow_ups,
    COALESCE(f.open_follow_ups, (0)::bigint) AS open_follow_ups,
    COALESCE(f.in_progress_follow_ups, (0)::bigint) AS in_progress_follow_ups,
    COALESCE(f.resolved_follow_ups, (0)::bigint) AS resolved_follow_ups,
    COALESCE(f.closed_follow_ups, (0)::bigint) AS closed_follow_ups,
    COALESCE(f.deferred_follow_ups, (0)::bigint) AS deferred_follow_ups,
    COALESCE(f.critical_outstanding, (0)::bigint) AS critical_outstanding,
    COALESCE(f.high_outstanding, (0)::bigint) AS high_outstanding,
    COALESCE(f.overdue_follow_ups, (0)::bigint) AS overdue_follow_ups,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM ((finance.financial_period_closures p
     LEFT JOIN finance.vw_financial_period_checklist_progress c ON ((c.period_closure_id = p.period_closure_id)))
     LEFT JOIN follow_up_summary f ON ((f.period_closure_id = p.period_closure_id)));


ALTER VIEW finance.vw_financial_period_close_management_dashboard OWNER TO postgres;

--
-- TOC entry 608 (class 1259 OID 37997)
-- Name: vw_financial_period_control_audit; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_control_audit AS
 SELECT fpc.closure_reference,
    fpc.period_start,
    fpc.period_end,
    fpc.closure_status,
    rc.checklist_id,
    rc.control_reference,
    rc.control_name,
    rc.completion_status,
    rc.review_status,
    preparer.employee_id AS preparer_id,
    (((preparer.first_name)::text || ' '::text) || (preparer.last_name)::text) AS prepared_by,
    rc.completed_at,
    rc.completion_notes,
    rc.evidence_reference,
    reviewer.employee_id AS reviewer_id,
    (((reviewer.first_name)::text || ' '::text) || (reviewer.last_name)::text) AS reviewed_by,
    rc.reviewed_at,
        CASE
            WHEN ((rc.completion_status)::text <> 'Completed'::text) THEN 'NOT COMPLETED'::text
            WHEN ((rc.review_status)::text = 'Pending'::text) THEN 'AWAITING REVIEW'::text
            WHEN ((rc.review_status)::text = 'Approved'::text) THEN 'REVIEW APPROVED'::text
            WHEN ((rc.review_status)::text = 'Rejected'::text) THEN 'REVIEW REJECTED'::text
            ELSE 'REVIEW STATUS UNKNOWN'::text
        END AS control_audit_result
   FROM (((finance.financial_period_closures fpc
     JOIN finance.financial_period_reconciliation_checklist rc ON ((rc.period_closure_id = fpc.period_closure_id)))
     LEFT JOIN core.employees preparer ON ((preparer.employee_id = rc.completed_by)))
     LEFT JOIN core.employees reviewer ON ((reviewer.employee_id = rc.reviewed_by)));


ALTER VIEW finance.vw_financial_period_control_audit OWNER TO postgres;

--
-- TOC entry 616 (class 1259 OID 38125)
-- Name: vw_financial_period_follow_up_details; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_follow_up_details AS
 SELECT f.follow_up_reference,
    c.closure_reference,
    f.control_reference,
    f.issue_title,
    f.issue_description,
    f.priority,
    f.follow_up_status,
    (((assigned.first_name)::text || ' '::text) || (assigned.last_name)::text) AS assigned_employee,
    (((raised.first_name)::text || ' '::text) || (raised.last_name)::text) AS raised_by_employee,
    f.due_date,
        CASE
            WHEN ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) THEN 'Completed'::text
            WHEN (f.due_date < CURRENT_DATE) THEN 'Overdue'::text
            WHEN (f.due_date = CURRENT_DATE) THEN 'Due Today'::text
            ELSE 'On Schedule'::text
        END AS deadline_status,
    f.resolution_notes,
    f.resolution_evidence_reference,
    f.resolved_at,
    f.created_at,
    f.updated_at
   FROM (((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures c ON ((c.period_closure_id = f.period_closure_id)))
     JOIN core.employees assigned ON ((assigned.employee_id = f.assigned_to)))
     JOIN core.employees raised ON ((raised.employee_id = f.raised_by)));


ALTER VIEW finance.vw_financial_period_follow_up_details OWNER TO postgres;

--
-- TOC entry 620 (class 1259 OID 38168)
-- Name: vw_financial_period_follow_up_employee_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_follow_up_employee_dashboard AS
 SELECT f.period_closure_id,
    p.closure_reference,
    f.assigned_to AS employee_id,
    e.first_name,
    e.last_name,
    count(*) AS total_assigned_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Deferred'::text)) AS deferred_follow_ups,
    count(*) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding,
    count(*) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding,
    count(*) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_follow_ups,
    min(f.due_date) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date >= CURRENT_DATE))) AS next_due_date,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM ((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
     JOIN core.employees e ON ((e.employee_id = f.assigned_to)))
  GROUP BY f.period_closure_id, p.closure_reference, f.assigned_to, e.first_name, e.last_name;


ALTER VIEW finance.vw_financial_period_follow_up_employee_dashboard OWNER TO postgres;

--
-- TOC entry 615 (class 1259 OID 38117)
-- Name: vw_financial_period_follow_up_summary; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_follow_up_summary AS
 SELECT c.closure_reference,
    f.assigned_to,
    (((e.first_name)::text || ' '::text) || (e.last_name)::text) AS assigned_employee,
    count(*) AS total_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS in_progress_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Resolved'::text)) AS resolved_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'Closed'::text)) AS closed_follow_ups,
    count(*) FILTER (WHERE ((f.priority)::text = 'Critical'::text)) AS critical_issues,
    count(*) FILTER (WHERE ((f.priority)::text = 'High'::text)) AS high_priority_issues,
    count(*) FILTER (WHERE ((f.due_date < CURRENT_DATE) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS overdue_follow_ups
   FROM ((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures c ON ((c.period_closure_id = f.period_closure_id)))
     JOIN core.employees e ON ((e.employee_id = f.assigned_to)))
  GROUP BY c.closure_reference, f.assigned_to, e.first_name, e.last_name;


ALTER VIEW finance.vw_financial_period_follow_up_summary OWNER TO postgres;

--
-- TOC entry 621 (class 1259 OID 38173)
-- Name: vw_financial_period_management_action_list; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_management_action_list AS
 SELECT f.follow_up_id,
    f.follow_up_reference,
    p.closure_reference,
    p.period_start,
    p.period_end,
    f.control_reference,
    f.issue_title,
    f.issue_description,
    f.priority,
    f.follow_up_status,
    f.assigned_to AS assigned_employee_id,
    assigned.first_name AS assigned_employee_first_name,
    assigned.last_name AS assigned_employee_last_name,
    f.raised_by AS raised_by_employee_id,
    raised.first_name AS raised_by_first_name,
    raised.last_name AS raised_by_last_name,
    f.due_date,
        CASE
            WHEN (f.due_date IS NULL) THEN 'No Deadline'::text
            WHEN ((f.follow_up_status)::text = 'Deferred'::text) THEN 'Deferred'::text
            WHEN ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[])) THEN 'Completed'::text
            WHEN (f.due_date < CURRENT_DATE) THEN 'Overdue'::text
            WHEN (f.due_date = CURRENT_DATE) THEN 'Due Today'::text
            ELSE 'On Schedule'::text
        END AS deadline_status,
    f.resolution_notes,
    f.resolution_evidence_reference,
    f.reopening_reason,
    f.created_at,
    f.updated_at
   FROM (((finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
     LEFT JOIN core.employees assigned ON ((assigned.employee_id = f.assigned_to)))
     LEFT JOIN core.employees raised ON ((raised.employee_id = f.raised_by)))
  WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying, 'Deferred'::character varying])::text[]));


ALTER VIEW finance.vw_financial_period_management_action_list OWNER TO postgres;

--
-- TOC entry 622 (class 1259 OID 38178)
-- Name: vw_financial_period_management_risk_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_management_risk_dashboard AS
 SELECT p.period_closure_id,
    p.closure_reference,
    p.period_start,
    p.period_end,
    p.closure_status,
    count(f.follow_up_id) AS total_follow_ups,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))) AS total_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Medium'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS medium_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.priority)::text = 'Low'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS low_outstanding_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'Open'::text)) AS open_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS risks_under_investigation,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = 'Deferred'::text)) AS deferred_risks,
    count(f.follow_up_id) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[]))) AS resolved_or_closed_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_risks,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date = CURRENT_DATE))) AS risks_due_today,
    count(f.follow_up_id) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date > CURRENT_DATE))) AS risks_with_future_deadlines,
    CURRENT_TIMESTAMP AS report_generated_at
   FROM (finance.financial_period_closures p
     LEFT JOIN finance.financial_period_follow_ups f ON ((f.period_closure_id = p.period_closure_id)))
  GROUP BY p.period_closure_id, p.closure_reference, p.period_start, p.period_end, p.closure_status;


ALTER VIEW finance.vw_financial_period_management_risk_dashboard OWNER TO postgres;

--
-- TOC entry 623 (class 1259 OID 38183)
-- Name: vw_financial_period_risk_by_control_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_financial_period_risk_by_control_dashboard AS
 SELECT p.period_closure_id,
    p.closure_reference,
    f.control_reference,
    count(*) AS total_follow_ups,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))) AS outstanding_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Critical'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS critical_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'High'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS high_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Medium'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS medium_issues,
    count(*) FILTER (WHERE (((f.priority)::text = 'Low'::text) AND ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])))) AS low_issues,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = 'In Progress'::text)) AS issues_under_investigation,
    count(*) FILTER (WHERE (((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[])) AND (f.due_date < CURRENT_DATE))) AS overdue_issues,
    count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Resolved'::character varying, 'Closed'::character varying])::text[]))) AS resolved_or_closed_issues,
    round(((100.0 * (count(*) FILTER (WHERE ((f.follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]))))::numeric) / (NULLIF(count(*), 0))::numeric), 2) AS outstanding_issue_percentage
   FROM (finance.financial_period_follow_ups f
     JOIN finance.financial_period_closures p ON ((p.period_closure_id = f.period_closure_id)))
  GROUP BY p.period_closure_id, p.closure_reference, f.control_reference;


ALTER VIEW finance.vw_financial_period_risk_by_control_dashboard OWNER TO postgres;

--
-- TOC entry 244 (class 1259 OID 33016)
-- Name: customer_orders; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_orders (
    order_id integer NOT NULL,
    order_reference character varying(30) NOT NULL,
    customer_id integer NOT NULL,
    delivery_address_id integer,
    order_channel character varying(20) NOT NULL,
    order_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expected_production_date date,
    expected_delivery_date date,
    order_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    order_notes text,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_channel CHECK (((order_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_order_dates CHECK (((expected_delivery_date IS NULL) OR (expected_production_date IS NULL) OR (expected_delivery_date >= expected_production_date))),
    CONSTRAINT chk_order_status CHECK (((order_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Confirmed'::character varying, 'Awaiting Payment'::character varying, 'Ready for Production'::character varying, 'In Production'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE sales.customer_orders OWNER TO postgres;

--
-- TOC entry 248 (class 1259 OID 33062)
-- Name: order_items; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_items (
    order_item_id integer NOT NULL,
    order_id integer NOT NULL,
    meal_id integer NOT NULL,
    quantity integer NOT NULL,
    portion_description character varying(100),
    unit_price numeric(12,2) NOT NULL,
    line_total numeric(14,2) GENERATED ALWAYS AS (((quantity)::numeric * unit_price)) STORED,
    special_instructions text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    mapping_id integer,
    modification_id integer,
    CONSTRAINT chk_order_item_price CHECK ((unit_price >= (0)::numeric)),
    CONSTRAINT chk_order_item_quantity CHECK ((quantity > 0))
);


ALTER TABLE sales.order_items OWNER TO postgres;

--
-- TOC entry 540 (class 1259 OID 37179)
-- Name: vw_management_sales_report; Type: VIEW; Schema: sales; Owner: postgres
--

CREATE VIEW sales.vw_management_sales_report AS
 WITH order_summary AS (
         SELECT oi.order_id,
            count(oi.order_item_id) AS total_order_lines,
            sum(oi.quantity) AS total_quantity,
            sum(oi.line_total) AS order_value
           FROM sales.order_items oi
          GROUP BY oi.order_id
        )
 SELECT co.order_id,
    co.order_reference,
    c.customer_name,
    c.customer_type,
    co.order_date,
    co.order_channel,
    co.order_status,
    co.expected_production_date,
    co.expected_delivery_date,
    COALESCE(os.total_order_lines, (0)::bigint) AS total_order_lines,
    COALESCE(os.total_quantity, (0)::bigint) AS total_quantity,
    COALESCE(os.order_value, (0)::numeric) AS order_value
   FROM ((sales.customer_orders co
     JOIN sales.customers c ON ((c.customer_id = co.customer_id)))
     LEFT JOIN order_summary os ON ((os.order_id = co.order_id)));


ALTER VIEW sales.vw_management_sales_report OWNER TO postgres;

--
-- TOC entry 542 (class 1259 OID 37189)
-- Name: vw_management_kpi_dashboard; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_management_kpi_dashboard AS
 WITH sales_kpis AS (
         SELECT count(*) AS total_orders,
            sum(vw_management_sales_report.order_value) AS total_order_value
           FROM sales.vw_management_sales_report
        ), finance_kpis AS (
         SELECT count(*) AS total_invoices,
            sum(vw_customer_collection_report.invoice_amount) AS total_invoiced,
            sum(vw_customer_collection_report.amount_collected) AS total_collected,
            sum(vw_customer_collection_report.outstanding_balance) AS total_outstanding
           FROM finance.vw_customer_collection_report
        )
 SELECT s.total_orders,
    s.total_order_value,
    f.total_invoices,
    f.total_invoiced,
    f.total_collected,
    f.total_outstanding
   FROM (sales_kpis s
     CROSS JOIN finance_kpis f);


ALTER VIEW finance.vw_management_kpi_dashboard OWNER TO postgres;

--
-- TOC entry 560 (class 1259 OID 37479)
-- Name: vw_supplier_accounts_payable; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_accounts_payable AS
 SELECT supplier_id,
    supplier_name,
    count(*) AS total_invoices,
    sum(invoice_amount) AS total_invoice_value,
    sum(total_paid) AS total_paid,
    sum(outstanding_balance) AS outstanding_balance,
    count(*) FILTER (WHERE (payment_status = 'PAID'::text)) AS paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'PARTIALLY PAID'::text)) AS partially_paid_invoices,
    count(*) FILTER (WHERE (payment_status = 'UNPAID'::text)) AS unpaid_invoices,
    count(*) FILTER (WHERE ((due_status = 'OVERDUE'::text) AND (outstanding_balance > (0)::numeric))) AS overdue_invoices
   FROM finance.vw_accounts_payable_dashboard
  GROUP BY supplier_id, supplier_name;


ALTER VIEW finance.vw_supplier_accounts_payable OWNER TO postgres;

--
-- TOC entry 572 (class 1259 OID 37594)
-- Name: vw_supplier_payment_bank_matching; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_payment_bank_matching AS
 SELECT bst.bank_transaction_id,
    bst.statement_reference,
    bst.transaction_reference AS bank_reference,
    bst.transaction_date,
    bst.transaction_amount AS bank_amount,
    sp.supplier_payment_id,
    sp.payment_reference AS erp_payment_reference,
    sp.payment_amount AS erp_amount,
    sp.payment_status,
        CASE
            WHEN (sp.supplier_payment_id IS NULL) THEN 'NO ERP PAYMENT'::text
            WHEN ((sp.payment_status)::text = 'Reversed'::text) THEN 'REVERSED PAYMENT'::text
            WHEN (bst.transaction_amount <> sp.payment_amount) THEN 'AMOUNT MISMATCH'::text
            WHEN ((bst.transaction_amount = sp.payment_amount) AND ((sp.payment_status)::text = 'Paid'::text)) THEN 'EXACT MATCH'::text
            ELSE 'STATUS REVIEW REQUIRED'::text
        END AS matching_result
   FROM (finance.bank_statement_transactions bst
     LEFT JOIN finance.supplier_payments sp ON ((((sp.payment_reference)::text = (bst.transaction_reference)::text) OR ((sp.payment_reference)::text = ('SPAY-'::text || replace((bst.transaction_reference)::text, 'BANK-TRF-'::text, 'DEMO-'::text))))));


ALTER VIEW finance.vw_supplier_payment_bank_matching OWNER TO postgres;

--
-- TOC entry 552 (class 1259 OID 37435)
-- Name: vw_supplier_performance; Type: VIEW; Schema: finance; Owner: postgres
--

CREATE VIEW finance.vw_supplier_performance AS
 SELECT supplier_name,
    count(*) AS purchase_order_count,
    sum(order_total) AS total_purchase_value,
    sum(total_ordered) AS total_ordered,
    sum(total_received) AS total_received,
    sum(total_accepted) AS total_accepted,
    sum(total_rejected) AS total_rejected,
    round(((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)), 2) AS acceptance_rate,
        CASE
            WHEN (sum(total_received) = (0)::numeric) THEN 'NO DELIVERY HISTORY'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (99)::numeric) THEN 'EXCELLENT'::text
            WHEN (((sum(total_accepted) * 100.0) / NULLIF(sum(total_received), (0)::numeric)) >= (97)::numeric) THEN 'GOOD'::text
            ELSE 'NEEDS IMPROVEMENT'::text
        END AS supplier_quality_rating
   FROM finance.vw_procurement_performance
  WHERE (delivery_status = 'FULLY RECEIVED'::text)
  GROUP BY supplier_name;


ALTER VIEW finance.vw_supplier_performance OWNER TO postgres;

--
-- TOC entry 230 (class 1259 OID 32843)
-- Name: employee_attendance; Type: TABLE; Schema: hr; Owner: postgres
--

CREATE TABLE hr.employee_attendance (
    attendance_id integer NOT NULL,
    employee_id integer NOT NULL,
    attendance_date date NOT NULL,
    time_in time without time zone,
    time_out time without time zone,
    attendance_status character varying(20) DEFAULT 'Present'::character varying NOT NULL,
    remarks text,
    recorded_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_attendance_status CHECK (((attendance_status)::text = ANY ((ARRAY['Present'::character varying, 'Absent'::character varying, 'Late'::character varying, 'On Leave'::character varying, 'Half Day'::character varying])::text[]))),
    CONSTRAINT chk_attendance_times CHECK (((time_in IS NULL) OR (time_out IS NULL) OR (time_out > time_in)))
);


ALTER TABLE hr.employee_attendance OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 32842)
-- Name: employee_attendance_attendance_id_seq; Type: SEQUENCE; Schema: hr; Owner: postgres
--

ALTER TABLE hr.employee_attendance ALTER COLUMN attendance_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME hr.employee_attendance_attendance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 232 (class 1259 OID 32867)
-- Name: employee_leave_requests; Type: TABLE; Schema: hr; Owner: postgres
--

CREATE TABLE hr.employee_leave_requests (
    leave_request_id integer NOT NULL,
    employee_id integer NOT NULL,
    leave_type character varying(30) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    reason text NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    approval_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_leave_dates CHECK ((end_date >= start_date)),
    CONSTRAINT chk_leave_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_leave_type CHECK ((length(TRIM(BOTH FROM leave_type)) > 0))
);


ALTER TABLE hr.employee_leave_requests OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 32866)
-- Name: employee_leave_requests_leave_request_id_seq; Type: SEQUENCE; Schema: hr; Owner: postgres
--

ALTER TABLE hr.employee_leave_requests ALTER COLUMN leave_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME hr.employee_leave_requests_leave_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 234 (class 1259 OID 32891)
-- Name: employee_payroll; Type: TABLE; Schema: hr; Owner: postgres
--

CREATE TABLE hr.employee_payroll (
    payroll_id integer NOT NULL,
    employee_id integer NOT NULL,
    payroll_month date NOT NULL,
    basic_salary numeric(12,2) NOT NULL,
    allowances numeric(12,2) DEFAULT 0 NOT NULL,
    deductions numeric(12,2) DEFAULT 0 NOT NULL,
    gross_salary numeric(12,2) GENERATED ALWAYS AS ((basic_salary + allowances)) STORED,
    net_salary numeric(12,2) GENERATED ALWAYS AS (((basic_salary + allowances) - deductions)) STORED,
    prepared_by integer,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    payment_date date,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_payroll_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Paid'::character varying])::text[]))),
    CONSTRAINT chk_salary_values CHECK (((basic_salary >= (0)::numeric) AND (allowances >= (0)::numeric) AND (deductions >= (0)::numeric) AND (deductions <= (basic_salary + allowances))))
);


ALTER TABLE hr.employee_payroll OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 32890)
-- Name: employee_payroll_payroll_id_seq; Type: SEQUENCE; Schema: hr; Owner: postgres
--

ALTER TABLE hr.employee_payroll ALTER COLUMN payroll_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME hr.employee_payroll_payroll_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 236 (class 1259 OID 32922)
-- Name: salary_payments; Type: TABLE; Schema: hr; Owner: postgres
--

CREATE TABLE hr.salary_payments (
    salary_payment_id integer NOT NULL,
    payroll_id integer NOT NULL,
    payment_amount numeric(12,2) NOT NULL,
    payment_date date NOT NULL,
    payment_method character varying(30) NOT NULL,
    payment_reference character varying(100),
    recorded_by integer NOT NULL,
    payment_status character varying(20) DEFAULT 'Completed'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_salary_payment_amount CHECK ((payment_amount > (0)::numeric)),
    CONSTRAINT chk_salary_payment_method CHECK (((payment_method)::text = ANY ((ARRAY['Bank Transfer'::character varying, 'Cash'::character varying, 'POS/Card'::character varying])::text[]))),
    CONSTRAINT chk_salary_payment_status CHECK (((payment_status)::text = ANY ((ARRAY['Pending'::character varying, 'Completed'::character varying, 'Failed'::character varying, 'Reversed'::character varying])::text[])))
);


ALTER TABLE hr.salary_payments OWNER TO postgres;

--
-- TOC entry 235 (class 1259 OID 32921)
-- Name: salary_payments_salary_payment_id_seq; Type: SEQUENCE; Schema: hr; Owner: postgres
--

ALTER TABLE hr.salary_payments ALTER COLUMN salary_payment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME hr.salary_payments_salary_payment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 464 (class 1259 OID 36088)
-- Name: batch_storage; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.batch_storage (
    batch_storage_id integer NOT NULL,
    batch_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    quantity_stored numeric(15,3) NOT NULL,
    last_updated timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_batch_storage_quantity CHECK ((quantity_stored >= (0)::numeric))
);


ALTER TABLE inventory.batch_storage OWNER TO postgres;

--
-- TOC entry 463 (class 1259 OID 36087)
-- Name: batch_storage_batch_storage_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.batch_storage ALTER COLUMN batch_storage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.batch_storage_batch_storage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 508 (class 1259 OID 36841)
-- Name: cycle_count_schedules; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.cycle_count_schedules (
    schedule_id integer NOT NULL,
    schedule_reference character varying(50) NOT NULL,
    item_id integer,
    storage_location_id integer,
    count_frequency character varying(20) NOT NULL,
    next_count_date date NOT NULL,
    assigned_to integer NOT NULL,
    schedule_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    last_count_date date,
    instructions text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_cycle_count_frequency CHECK (((count_frequency)::text = ANY ((ARRAY['Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying, 'Quarterly'::character varying, 'Annually'::character varying])::text[]))),
    CONSTRAINT chk_cycle_count_status CHECK (((schedule_status)::text = ANY ((ARRAY['Active'::character varying, 'Paused'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_cycle_count_target CHECK (((item_id IS NOT NULL) OR (storage_location_id IS NOT NULL)))
);


ALTER TABLE inventory.cycle_count_schedules OWNER TO postgres;

--
-- TOC entry 507 (class 1259 OID 36840)
-- Name: cycle_count_schedules_schedule_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.cycle_count_schedules ALTER COLUMN schedule_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.cycle_count_schedules_schedule_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 484 (class 1259 OID 36457)
-- Name: expired_stock; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.expired_stock (
    expired_stock_id integer NOT NULL,
    expiry_reference character varying(50) NOT NULL,
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    expired_quantity numeric(15,3) NOT NULL,
    expiry_date date NOT NULL,
    identified_by integer NOT NULL,
    verified_by integer,
    approved_by integer,
    disposal_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    disposal_date timestamp with time zone,
    disposal_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expired_stock_quantity CHECK ((expired_quantity > (0)::numeric)),
    CONSTRAINT chk_expired_stock_status CHECK (((disposal_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Disposed'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.expired_stock OWNER TO postgres;

--
-- TOC entry 483 (class 1259 OID 36456)
-- Name: expired_stock_expired_stock_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.expired_stock ALTER COLUMN expired_stock_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.expired_stock_expired_stock_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 502 (class 1259 OID 36738)
-- Name: expiry_monitoring; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.expiry_monitoring (
    expiry_monitoring_id integer NOT NULL,
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    expiry_date date NOT NULL,
    alert_stage character varying(20) NOT NULL,
    alert_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    acknowledged_by integer,
    acknowledged_at timestamp with time zone,
    action_taken text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_expiry_alert_stage CHECK (((alert_stage)::text = ANY ((ARRAY['30 Days'::character varying, '14 Days'::character varying, '7 Days'::character varying, 'Expiry Date'::character varying, 'Expired'::character varying])::text[]))),
    CONSTRAINT chk_expiry_alert_status CHECK (((alert_status)::text = ANY ((ARRAY['Open'::character varying, 'Acknowledged'::character varying, 'Resolved'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.expiry_monitoring OWNER TO postgres;

--
-- TOC entry 501 (class 1259 OID 36737)
-- Name: expiry_monitoring_expiry_monitoring_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.expiry_monitoring ALTER COLUMN expiry_monitoring_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.expiry_monitoring_expiry_monitoring_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 457 (class 1259 OID 36006)
-- Name: goods_receipt_items_goods_receipt_item_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.goods_receipt_items ALTER COLUMN goods_receipt_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.goods_receipt_items_goods_receipt_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 455 (class 1259 OID 35975)
-- Name: goods_receipts_goods_receipt_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.goods_receipts ALTER COLUMN goods_receipt_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.goods_receipts_goods_receipt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 492 (class 1259 OID 36610)
-- Name: inventory_approvals; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.inventory_approvals (
    inventory_approval_id integer NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    approval_level integer DEFAULT 1 NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_by integer NOT NULL,
    reviewed_by integer,
    submission_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decision_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_approval_level CHECK ((approval_level > 0)),
    CONSTRAINT chk_inventory_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.inventory_approvals OWNER TO postgres;

--
-- TOC entry 491 (class 1259 OID 36609)
-- Name: inventory_approvals_inventory_approval_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.inventory_approvals ALTER COLUMN inventory_approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_approvals_inventory_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 494 (class 1259 OID 36634)
-- Name: inventory_audit_logs; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.inventory_audit_logs (
    audit_log_id integer NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    action_type character varying(30) NOT NULL,
    previous_values jsonb,
    new_values jsonb,
    changed_by integer NOT NULL,
    change_reason text,
    change_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_audit_action CHECK (((action_type)::text = ANY ((ARRAY['INSERT'::character varying, 'UPDATE'::character varying, 'DELETE'::character varying, 'APPROVAL'::character varying, 'REJECTION'::character varying, 'CANCELLATION'::character varying])::text[])))
);


ALTER TABLE inventory.inventory_audit_logs OWNER TO postgres;

--
-- TOC entry 493 (class 1259 OID 36633)
-- Name: inventory_audit_logs_audit_log_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.inventory_audit_logs ALTER COLUMN audit_log_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_audit_logs_audit_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 490 (class 1259 OID 36591)
-- Name: inventory_documents; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.inventory_documents (
    inventory_document_id integer NOT NULL,
    document_reference character varying(50) NOT NULL,
    document_type character varying(40) NOT NULL,
    reference_type character varying(50) NOT NULL,
    reference_id integer NOT NULL,
    file_name character varying(255) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    upload_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_document_type CHECK (((document_type)::text = ANY ((ARRAY['Delivery Note'::character varying, 'Inspection Report'::character varying, 'Stock Adjustment Approval'::character varying, 'Wastage Report'::character varying, 'Stocktake Report'::character varying, 'Disposal Approval'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.inventory_documents OWNER TO postgres;

--
-- TOC entry 489 (class 1259 OID 36590)
-- Name: inventory_documents_inventory_document_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.inventory_documents ALTER COLUMN inventory_document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_documents_inventory_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 500 (class 1259 OID 36699)
-- Name: inventory_valuations; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.inventory_valuations (
    valuation_id integer NOT NULL,
    valuation_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    valuation_date date NOT NULL,
    quantity_valued numeric(15,3) NOT NULL,
    unit_cost numeric(15,4) NOT NULL,
    total_value numeric(18,4) GENERATED ALWAYS AS ((quantity_valued * unit_cost)) STORED,
    currency_id integer NOT NULL,
    valuation_method character varying(20) NOT NULL,
    prepared_by integer NOT NULL,
    approved_by integer,
    valuation_status character varying(20) DEFAULT 'Draft'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_valuation_method CHECK (((valuation_method)::text = ANY ((ARRAY['FIFO'::character varying, 'Weighted Average'::character varying, 'Standard Cost'::character varying])::text[]))),
    CONSTRAINT chk_valuation_quantities CHECK (((quantity_valued >= (0)::numeric) AND (unit_cost >= (0)::numeric))),
    CONSTRAINT chk_valuation_status CHECK (((valuation_status)::text = ANY ((ARRAY['Draft'::character varying, 'Pending Approval'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE inventory.inventory_valuations OWNER TO postgres;

--
-- TOC entry 499 (class 1259 OID 36698)
-- Name: inventory_valuations_valuation_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.inventory_valuations ALTER COLUMN valuation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.inventory_valuations_valuation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 438 (class 1259 OID 35774)
-- Name: item_categories; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.item_categories (
    category_id integer NOT NULL,
    category_name character varying(100) NOT NULL,
    category_code character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_category_name CHECK ((length(TRIM(BOTH FROM category_name)) > 0))
);


ALTER TABLE inventory.item_categories OWNER TO postgres;

--
-- TOC entry 437 (class 1259 OID 35773)
-- Name: item_categories_category_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.item_categories ALTER COLUMN category_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_categories_category_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 498 (class 1259 OID 36674)
-- Name: item_costs; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.item_costs (
    item_cost_id integer NOT NULL,
    item_id integer NOT NULL,
    cost_method character varying(20) DEFAULT 'Weighted Average'::character varying NOT NULL,
    unit_cost numeric(15,4) NOT NULL,
    currency_id integer NOT NULL,
    effective_date date NOT NULL,
    source_type character varying(40),
    source_reference_id integer,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_item_cost_method CHECK (((cost_method)::text = ANY ((ARRAY['FIFO'::character varying, 'Weighted Average'::character varying, 'Standard Cost'::character varying])::text[]))),
    CONSTRAINT chk_item_unit_cost CHECK ((unit_cost >= (0)::numeric))
);


ALTER TABLE inventory.item_costs OWNER TO postgres;

--
-- TOC entry 497 (class 1259 OID 36673)
-- Name: item_costs_item_cost_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.item_costs ALTER COLUMN item_cost_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_costs_item_cost_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 496 (class 1259 OID 36649)
-- Name: item_reorder_settings; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.item_reorder_settings (
    reorder_setting_id integer NOT NULL,
    item_id integer NOT NULL,
    preferred_supplier_id integer,
    reorder_level numeric(15,3) NOT NULL,
    reorder_quantity numeric(15,3) NOT NULL,
    maximum_stock_level numeric(15,3),
    lead_time_days integer,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_maximum_stock CHECK (((maximum_stock_level IS NULL) OR (maximum_stock_level >= reorder_level))),
    CONSTRAINT chk_reorder_level CHECK ((reorder_level >= (0)::numeric)),
    CONSTRAINT chk_reorder_quantity CHECK ((reorder_quantity > (0)::numeric)),
    CONSTRAINT chk_supplier_lead_time CHECK (((lead_time_days IS NULL) OR (lead_time_days >= 0)))
);


ALTER TABLE inventory.item_reorder_settings OWNER TO postgres;

--
-- TOC entry 495 (class 1259 OID 36648)
-- Name: item_reorder_settings_reorder_setting_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.item_reorder_settings ALTER COLUMN reorder_setting_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_reorder_settings_reorder_setting_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 446 (class 1259 OID 35853)
-- Name: item_unit_conversions; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.item_unit_conversions (
    item_unit_conversion_id integer NOT NULL,
    item_id integer NOT NULL,
    from_unit_id integer NOT NULL,
    to_unit_id integer NOT NULL,
    conversion_factor numeric(15,6) NOT NULL,
    is_default_purchase_unit boolean DEFAULT false NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_item_conversion_factor CHECK ((conversion_factor > (0)::numeric)),
    CONSTRAINT chk_item_conversion_units CHECK ((from_unit_id <> to_unit_id))
);


ALTER TABLE inventory.item_unit_conversions OWNER TO postgres;

--
-- TOC entry 445 (class 1259 OID 35852)
-- Name: item_unit_conversions_item_unit_conversion_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.item_unit_conversions ALTER COLUMN item_unit_conversion_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.item_unit_conversions_item_unit_conversion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 444 (class 1259 OID 35825)
-- Name: items; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.items (
    item_id integer NOT NULL,
    item_name character varying(150) NOT NULL,
    item_code character varying(50) NOT NULL,
    category_id integer NOT NULL,
    stock_unit_id integer NOT NULL,
    description text,
    minimum_stock_level numeric(15,3) DEFAULT 0 NOT NULL,
    is_perishable boolean DEFAULT false NOT NULL,
    requires_temperature_control boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_item_name CHECK ((length(TRIM(BOTH FROM item_name)) > 0)),
    CONSTRAINT chk_inventory_minimum_stock CHECK ((minimum_stock_level >= (0)::numeric))
);


ALTER TABLE inventory.items OWNER TO postgres;

--
-- TOC entry 443 (class 1259 OID 35824)
-- Name: items_item_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.items ALTER COLUMN item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.items_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 544 (class 1259 OID 37195)
-- Name: meal_inventory_mappings; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.meal_inventory_mappings (
    mapping_id integer NOT NULL,
    meal_id integer NOT NULL,
    item_id integer NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE inventory.meal_inventory_mappings OWNER TO postgres;

--
-- TOC entry 543 (class 1259 OID 37194)
-- Name: meal_inventory_mappings_mapping_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

CREATE SEQUENCE inventory.meal_inventory_mappings_mapping_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE inventory.meal_inventory_mappings_mapping_id_seq OWNER TO postgres;

--
-- TOC entry 8649 (class 0 OID 0)
-- Dependencies: 543
-- Name: meal_inventory_mappings_mapping_id_seq; Type: SEQUENCE OWNED BY; Schema: inventory; Owner: postgres
--

ALTER SEQUENCE inventory.meal_inventory_mappings_mapping_id_seq OWNED BY inventory.meal_inventory_mappings.mapping_id;


--
-- TOC entry 548 (class 1259 OID 37335)
-- Name: quality_releases; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.quality_releases (
    quality_release_id integer NOT NULL,
    production_batch_id integer NOT NULL,
    inspection_id integer NOT NULL,
    stock_batch_id integer NOT NULL,
    requested_quantity numeric(12,3) NOT NULL,
    source_location_id integer NOT NULL,
    destination_location_id integer NOT NULL,
    submitted_by integer NOT NULL,
    inventory_approval_id integer,
    executed_by integer,
    release_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    released_at timestamp with time zone,
    stock_movement_id integer,
    CONSTRAINT chk_quality_release_locations CHECK ((source_location_id <> destination_location_id)),
    CONSTRAINT chk_quality_release_quantity CHECK ((requested_quantity > (0)::numeric)),
    CONSTRAINT chk_quality_release_status CHECK (((release_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Released'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.quality_releases OWNER TO postgres;

--
-- TOC entry 547 (class 1259 OID 37334)
-- Name: quality_releases_quality_release_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.quality_releases ALTER COLUMN quality_release_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.quality_releases_quality_release_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 510 (class 1259 OID 36871)
-- Name: reorder_history; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.reorder_history (
    reorder_history_id integer NOT NULL,
    item_id integer NOT NULL,
    reorder_setting_id integer,
    stock_alert_id integer,
    replenishment_request_id integer,
    stock_quantity_at_alert numeric(15,3) NOT NULL,
    reorder_level numeric(15,3) NOT NULL,
    suggested_quantity numeric(15,3) NOT NULL,
    reorder_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    recorded_by integer,
    reorder_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reorder_history_quantities CHECK (((stock_quantity_at_alert >= (0)::numeric) AND (reorder_level >= (0)::numeric) AND (suggested_quantity > (0)::numeric))),
    CONSTRAINT chk_reorder_history_status CHECK (((reorder_status)::text = ANY ((ARRAY['Pending'::character varying, 'Requested'::character varying, 'Ordered'::character varying, 'Received'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.reorder_history OWNER TO postgres;

--
-- TOC entry 509 (class 1259 OID 36870)
-- Name: reorder_history_reorder_history_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.reorder_history ALTER COLUMN reorder_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.reorder_history_reorder_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 472 (class 1259 OID 36235)
-- Name: stock_adjustments; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_adjustments (
    adjustment_id integer NOT NULL,
    adjustment_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    batch_id integer,
    adjustment_type character varying(30) NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    adjustment_quantity numeric(15,3) GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    adjustment_reason text NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_adjustment_approval CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_adjustment_quantities CHECK (((system_quantity >= (0)::numeric) AND (physical_quantity >= (0)::numeric))),
    CONSTRAINT chk_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Stock Correction'::character varying, 'Wastage'::character varying, 'Damage'::character varying, 'Expiry'::character varying, 'Stock Gain'::character varying, 'Stock Loss'::character varying])::text[])))
);


ALTER TABLE inventory.stock_adjustments OWNER TO postgres;

--
-- TOC entry 471 (class 1259 OID 36234)
-- Name: stock_adjustments_adjustment_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 478 (class 1259 OID 36341)
-- Name: stock_alerts; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_alerts (
    stock_alert_id integer NOT NULL,
    alert_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer,
    current_quantity numeric(15,3) NOT NULL,
    minimum_stock_level numeric(15,3) NOT NULL,
    alert_type character varying(30) NOT NULL,
    alert_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    generated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    acknowledged_by integer,
    acknowledged_at timestamp with time zone,
    resolved_at timestamp with time zone,
    alert_notes text,
    CONSTRAINT chk_stock_alert_quantities CHECK (((current_quantity >= (0)::numeric) AND (minimum_stock_level >= (0)::numeric))),
    CONSTRAINT chk_stock_alert_status CHECK (((alert_status)::text = ANY ((ARRAY['Open'::character varying, 'Acknowledged'::character varying, 'Resolved'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_stock_alert_type CHECK (((alert_type)::text = ANY ((ARRAY['Low Stock'::character varying, 'Out of Stock'::character varying, 'Reorder Required'::character varying])::text[])))
);


ALTER TABLE inventory.stock_alerts OWNER TO postgres;

--
-- TOC entry 477 (class 1259 OID 36340)
-- Name: stock_alerts_stock_alert_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_alerts ALTER COLUMN stock_alert_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_alerts_stock_alert_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 452 (class 1259 OID 35919)
-- Name: stock_balances; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_balances (
    stock_balance_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    quantity_on_hand numeric(15,3) DEFAULT 0 NOT NULL,
    quantity_reserved numeric(15,3) DEFAULT 0 NOT NULL,
    quantity_available numeric(15,3),
    last_updated timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_quantities CHECK (((quantity_on_hand >= (0)::numeric) AND (quantity_reserved >= (0)::numeric) AND (quantity_reserved <= quantity_on_hand)))
);


ALTER TABLE inventory.stock_balances OWNER TO postgres;

--
-- TOC entry 451 (class 1259 OID 35918)
-- Name: stock_balances_stock_balance_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_balances ALTER COLUMN stock_balance_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_balances_stock_balance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 462 (class 1259 OID 36064)
-- Name: stock_batches; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_batches (
    batch_id integer NOT NULL,
    item_id integer NOT NULL,
    goods_receipt_item_id integer,
    batch_number character varying(100) NOT NULL,
    supplier_batch_number character varying(100),
    manufacturing_date date,
    received_date date DEFAULT CURRENT_DATE NOT NULL,
    expiry_date date,
    batch_quantity numeric(15,3) NOT NULL,
    remaining_quantity numeric(15,3) NOT NULL,
    batch_status character varying(20) DEFAULT 'Available'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    CONSTRAINT chk_batch_dates CHECK (((expiry_date IS NULL) OR (manufacturing_date IS NULL) OR (expiry_date >= manufacturing_date))),
    CONSTRAINT chk_batch_quantities CHECK (((batch_quantity > (0)::numeric) AND (remaining_quantity >= (0)::numeric) AND (remaining_quantity <= batch_quantity))),
    CONSTRAINT chk_batch_status CHECK (((batch_status)::text = ANY ((ARRAY['Available'::character varying, 'Reserved'::character varying, 'Quarantined'::character varying, 'Expired'::character varying, 'Depleted'::character varying, 'Disposed'::character varying])::text[])))
);


ALTER TABLE inventory.stock_batches OWNER TO postgres;

--
-- TOC entry 461 (class 1259 OID 36063)
-- Name: stock_batches_batch_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_batches ALTER COLUMN batch_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_batches_batch_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 468 (class 1259 OID 36147)
-- Name: stock_issues; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_issues (
    stock_issue_id integer NOT NULL,
    issue_reference character varying(50) NOT NULL,
    order_id integer NOT NULL,
    reservation_id integer,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    issued_quantity numeric(15,3) NOT NULL,
    issued_by integer NOT NULL,
    received_by integer NOT NULL,
    issue_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    issue_status character varying(20) DEFAULT 'Issued'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_issue_quantity CHECK ((issued_quantity > (0)::numeric)),
    CONSTRAINT chk_stock_issue_status CHECK (((issue_status)::text = ANY ((ARRAY['Issued'::character varying, 'Partially Returned'::character varying, 'Returned'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_issues OWNER TO postgres;

--
-- TOC entry 467 (class 1259 OID 36146)
-- Name: stock_issues_stock_issue_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_issues ALTER COLUMN stock_issue_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_issues_stock_issue_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 512 (class 1259 OID 36909)
-- Name: stock_movement_approvals; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_movement_approvals (
    movement_approval_id integer NOT NULL,
    stock_movement_id integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    submitted_by integer NOT NULL,
    reviewed_by integer,
    submission_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decision_date timestamp with time zone,
    approval_comments text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_movement_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Returned for Revision'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_movement_approvals OWNER TO postgres;

--
-- TOC entry 511 (class 1259 OID 36908)
-- Name: stock_movement_approvals_movement_approval_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_movement_approvals ALTER COLUMN movement_approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_movement_approvals_movement_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 454 (class 1259 OID 35943)
-- Name: stock_movements; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_movements (
    stock_movement_id integer NOT NULL,
    item_id integer NOT NULL,
    movement_type character varying(30) NOT NULL,
    quantity numeric(15,3) NOT NULL,
    from_location_id integer,
    to_location_id integer,
    movement_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reference_type character varying(50),
    reference_id integer,
    movement_reason text,
    recorded_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    batch_id integer,
    CONSTRAINT chk_stock_movement_locations CHECK ((from_location_id IS DISTINCT FROM to_location_id)),
    CONSTRAINT chk_stock_movement_quantity CHECK ((quantity > (0)::numeric)),
    CONSTRAINT chk_stock_movement_type CHECK (((movement_type)::text = ANY ((ARRAY['Receipt'::character varying, 'Issue'::character varying, 'Return'::character varying, 'Transfer'::character varying, 'Adjustment In'::character varying, 'Adjustment Out'::character varying, 'Wastage'::character varying, 'Reservation'::character varying, 'Reservation Release'::character varying])::text[])))
);


ALTER TABLE inventory.stock_movements OWNER TO postgres;

--
-- TOC entry 453 (class 1259 OID 35942)
-- Name: stock_movements_stock_movement_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_movements ALTER COLUMN stock_movement_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_movements_stock_movement_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 460 (class 1259 OID 36041)
-- Name: stock_receipt_inspections; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_receipt_inspections (
    inspection_id integer NOT NULL,
    goods_receipt_item_id integer NOT NULL,
    inspection_type character varying(30) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    inspected_by integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    quantity_inspected numeric(15,3),
    inspection_notes text,
    corrective_action text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_quantity_inspected CHECK (((quantity_inspected IS NULL) OR (quantity_inspected >= (0)::numeric))),
    CONSTRAINT chk_receipt_inspection_result CHECK (((inspection_result)::text = ANY ((ARRAY['Passed'::character varying, 'Failed'::character varying, 'Conditional'::character varying])::text[]))),
    CONSTRAINT chk_receipt_inspection_type CHECK (((inspection_type)::text = ANY ((ARRAY['Quantity'::character varying, 'Quality'::character varying, 'Packaging'::character varying, 'Temperature'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.stock_receipt_inspections OWNER TO postgres;

--
-- TOC entry 459 (class 1259 OID 36040)
-- Name: stock_receipt_inspections_inspection_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_receipt_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_receipt_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 506 (class 1259 OID 36806)
-- Name: stock_reconciliation_items; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_reconciliation_items (
    reconciliation_item_id integer NOT NULL,
    reconciliation_id integer NOT NULL,
    stocktake_item_id integer NOT NULL,
    item_id integer NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    variance_quantity numeric(15,3) GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    investigation_notes text,
    resolution_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    resolved_by integer,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reconciliation_item_quantities CHECK (((system_quantity >= (0)::numeric) AND (physical_quantity >= (0)::numeric))),
    CONSTRAINT chk_reconciliation_item_status CHECK (((resolution_status)::text = ANY ((ARRAY['Pending'::character varying, 'Investigating'::character varying, 'Resolved'::character varying, 'Disputed'::character varying])::text[])))
);


ALTER TABLE inventory.stock_reconciliation_items OWNER TO postgres;

--
-- TOC entry 505 (class 1259 OID 36805)
-- Name: stock_reconciliation_items_reconciliation_item_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_reconciliation_items ALTER COLUMN reconciliation_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_reconciliation_items_reconciliation_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 504 (class 1259 OID 36768)
-- Name: stock_reconciliations; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_reconciliations (
    reconciliation_id integer NOT NULL,
    reconciliation_reference character varying(50) NOT NULL,
    stocktake_id integer NOT NULL,
    reconciliation_date date NOT NULL,
    total_items_reviewed integer DEFAULT 0 NOT NULL,
    items_with_variance integer DEFAULT 0 NOT NULL,
    reconciliation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    prepared_by integer NOT NULL,
    reviewed_by integer,
    approved_by integer,
    review_notes text,
    approval_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reconciliation_counts CHECK (((total_items_reviewed >= 0) AND (items_with_variance >= 0) AND (items_with_variance <= total_items_reviewed))),
    CONSTRAINT chk_reconciliation_status CHECK (((reconciliation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_reconciliations OWNER TO postgres;

--
-- TOC entry 503 (class 1259 OID 36767)
-- Name: stock_reconciliations_reconciliation_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_reconciliations ALTER COLUMN reconciliation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_reconciliations_reconciliation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 480 (class 1259 OID 36371)
-- Name: stock_replenishment_requests; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_replenishment_requests (
    replenishment_request_id integer NOT NULL,
    replenishment_reference character varying(50) NOT NULL,
    stock_alert_id integer,
    purchase_request_id integer,
    item_id integer NOT NULL,
    requested_quantity numeric(15,3) NOT NULL,
    request_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by integer NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_replenishment_quantity CHECK ((requested_quantity > (0)::numeric)),
    CONSTRAINT chk_replenishment_status CHECK (((request_status)::text = ANY ((ARRAY['Pending'::character varying, 'Submitted'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Ordered'::character varying, 'Received'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_replenishment_requests OWNER TO postgres;

--
-- TOC entry 479 (class 1259 OID 36370)
-- Name: stock_replenishment_requests_replenishment_request_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_replenishment_requests ALTER COLUMN replenishment_request_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_replenishment_requests_replenishment_request_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 466 (class 1259 OID 36108)
-- Name: stock_reservations; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_reservations (
    reservation_id integer NOT NULL,
    reservation_reference character varying(50) NOT NULL,
    order_id integer NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    storage_location_id integer NOT NULL,
    reserved_quantity numeric(15,3) NOT NULL,
    released_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    reservation_status character varying(20) DEFAULT 'Active'::character varying NOT NULL,
    reserved_by integer NOT NULL,
    reservation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_reservation_quantities CHECK (((reserved_quantity > (0)::numeric) AND (released_quantity >= (0)::numeric) AND (released_quantity <= reserved_quantity))),
    CONSTRAINT chk_reservation_status CHECK (((reservation_status)::text = ANY ((ARRAY['Active'::character varying, 'Partially Released'::character varying, 'Released'::character varying, 'Consumed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_reservations OWNER TO postgres;

--
-- TOC entry 465 (class 1259 OID 36107)
-- Name: stock_reservations_reservation_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_reservations ALTER COLUMN reservation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_reservations_reservation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 470 (class 1259 OID 36192)
-- Name: stock_returns; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_returns (
    stock_return_id integer NOT NULL,
    return_reference character varying(50) NOT NULL,
    stock_issue_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    returned_quantity numeric(15,3) NOT NULL,
    accepted_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    rejected_quantity numeric(15,3) DEFAULT 0 NOT NULL,
    returned_by integer NOT NULL,
    received_by integer NOT NULL,
    return_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    return_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    inspection_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stock_return_quantities CHECK (((returned_quantity > (0)::numeric) AND (accepted_quantity >= (0)::numeric) AND (rejected_quantity >= (0)::numeric) AND ((accepted_quantity + rejected_quantity) <= returned_quantity))),
    CONSTRAINT chk_stock_return_status CHECK (((return_status)::text = ANY ((ARRAY['Pending'::character varying, 'Accepted'::character varying, 'Partially Accepted'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_returns OWNER TO postgres;

--
-- TOC entry 469 (class 1259 OID 36191)
-- Name: stock_returns_stock_return_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_returns ALTER COLUMN stock_return_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_returns_stock_return_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 514 (class 1259 OID 36936)
-- Name: stock_transfer_history; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_transfer_history (
    transfer_history_id integer NOT NULL,
    stock_transfer_id integer NOT NULL,
    previous_status character varying(20),
    new_status character varying(20) NOT NULL,
    changed_by integer NOT NULL,
    change_reason text,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_transfer_history_status CHECK (((new_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'In Transit'::character varying, 'Received'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_transfer_history OWNER TO postgres;

--
-- TOC entry 513 (class 1259 OID 36935)
-- Name: stock_transfer_history_transfer_history_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_transfer_history ALTER COLUMN transfer_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_transfer_history_transfer_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 486 (class 1259 OID 36501)
-- Name: stock_transfers; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_transfers (
    stock_transfer_id integer NOT NULL,
    transfer_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    from_location_id integer NOT NULL,
    to_location_id integer NOT NULL,
    transfer_quantity numeric(15,3) NOT NULL,
    requested_by integer NOT NULL,
    approved_by integer,
    dispatched_by integer,
    received_by integer,
    transfer_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    dispatch_date timestamp with time zone,
    receipt_date timestamp with time zone,
    transfer_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_transfer_locations CHECK ((from_location_id <> to_location_id)),
    CONSTRAINT chk_transfer_quantity CHECK ((transfer_quantity > (0)::numeric)),
    CONSTRAINT chk_transfer_status CHECK (((transfer_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'In Transit'::character varying, 'Received'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE inventory.stock_transfers OWNER TO postgres;

--
-- TOC entry 485 (class 1259 OID 36500)
-- Name: stock_transfers_stock_transfer_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_transfers ALTER COLUMN stock_transfer_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_transfers_stock_transfer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 482 (class 1259 OID 36406)
-- Name: stock_wastage; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stock_wastage (
    wastage_id integer NOT NULL,
    wastage_reference character varying(50) NOT NULL,
    item_id integer NOT NULL,
    batch_id integer,
    storage_location_id integer,
    order_id integer,
    wastage_stage character varying(30) NOT NULL,
    wastage_quantity numeric(15,3) NOT NULL,
    wastage_reason text NOT NULL,
    recorded_by integer NOT NULL,
    approved_by integer,
    verified_by integer,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    wastage_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_wastage_approval CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_wastage_quantity CHECK ((wastage_quantity > (0)::numeric)),
    CONSTRAINT chk_wastage_stage CHECK (((wastage_stage)::text = ANY ((ARRAY['Preparation'::character varying, 'Cooking'::character varying, 'Cooling'::character varying, 'Packaging'::character varying, 'Storage'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.stock_wastage OWNER TO postgres;

--
-- TOC entry 481 (class 1259 OID 36405)
-- Name: stock_wastage_wastage_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stock_wastage ALTER COLUMN wastage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stock_wastage_wastage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 476 (class 1259 OID 36307)
-- Name: stocktake_items; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stocktake_items (
    stocktake_item_id integer NOT NULL,
    stocktake_id integer NOT NULL,
    item_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    system_quantity numeric(15,3) NOT NULL,
    physical_quantity numeric(15,3) NOT NULL,
    variance_quantity numeric(15,3) GENERATED ALWAYS AS ((physical_quantity - system_quantity)) STORED,
    counted_by integer NOT NULL,
    counting_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stocktake_quantities CHECK (((system_quantity >= (0)::numeric) AND (physical_quantity >= (0)::numeric)))
);


ALTER TABLE inventory.stocktake_items OWNER TO postgres;

--
-- TOC entry 475 (class 1259 OID 36306)
-- Name: stocktake_items_stocktake_item_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stocktake_items ALTER COLUMN stocktake_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stocktake_items_stocktake_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 474 (class 1259 OID 36277)
-- Name: stocktakes; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.stocktakes (
    stocktake_id integer NOT NULL,
    stocktake_reference character varying(50) NOT NULL,
    warehouse_id integer NOT NULL,
    stocktake_date date NOT NULL,
    stocktake_type character varying(20) DEFAULT 'Daily'::character varying NOT NULL,
    conducted_by integer NOT NULL,
    verified_by integer,
    stocktake_status character varying(20) DEFAULT 'In Progress'::character varying NOT NULL,
    remarks text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_stocktake_status CHECK (((stocktake_status)::text = ANY ((ARRAY['In Progress'::character varying, 'Completed'::character varying, 'Under Review'::character varying, 'Approved'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_stocktake_type CHECK (((stocktake_type)::text = ANY ((ARRAY['Daily'::character varying, 'Weekly'::character varying, 'Monthly'::character varying, 'Annual'::character varying, 'Ad Hoc'::character varying])::text[])))
);


ALTER TABLE inventory.stocktakes OWNER TO postgres;

--
-- TOC entry 473 (class 1259 OID 36276)
-- Name: stocktakes_stocktake_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.stocktakes ALTER COLUMN stocktake_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.stocktakes_stocktake_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 450 (class 1259 OID 35898)
-- Name: storage_locations; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.storage_locations (
    storage_location_id integer NOT NULL,
    warehouse_id integer NOT NULL,
    location_name character varying(100) NOT NULL,
    location_code character varying(30) NOT NULL,
    storage_condition character varying(30) DEFAULT 'Normal'::character varying NOT NULL,
    temperature_min numeric(6,2),
    temperature_max numeric(6,2),
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    allows_available_stock boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_storage_condition CHECK (((storage_condition)::text = ANY ((ARRAY['Normal'::character varying, 'Refrigerated'::character varying, 'Frozen'::character varying, 'Dry'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_storage_location_name CHECK ((length(TRIM(BOTH FROM location_name)) > 0)),
    CONSTRAINT chk_storage_temperature CHECK (((temperature_min IS NULL) OR (temperature_max IS NULL) OR (temperature_max >= temperature_min)))
);


ALTER TABLE inventory.storage_locations OWNER TO postgres;

--
-- TOC entry 449 (class 1259 OID 35897)
-- Name: storage_locations_storage_location_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.storage_locations ALTER COLUMN storage_location_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.storage_locations_storage_location_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 488 (class 1259 OID 36558)
-- Name: temperature_logs; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.temperature_logs (
    temperature_log_id integer NOT NULL,
    storage_location_id integer NOT NULL,
    temperature_reading numeric(6,2) NOT NULL,
    recorded_by integer NOT NULL,
    reading_period character varying(20) NOT NULL,
    reading_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    temperature_status character varying(20) DEFAULT 'Pending Review'::character varying NOT NULL,
    reported_to integer,
    corrective_action text,
    action_taken_by integer,
    action_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_temperature_log_status CHECK (((temperature_status)::text = ANY ((ARRAY['Within Range'::character varying, 'Out of Range'::character varying, 'Pending Review'::character varying, 'Resolved'::character varying])::text[]))),
    CONSTRAINT chk_temperature_reading_period CHECK (((reading_period)::text = ANY ((ARRAY['Morning'::character varying, 'Evening'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.temperature_logs OWNER TO postgres;

--
-- TOC entry 487 (class 1259 OID 36557)
-- Name: temperature_logs_temperature_log_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.temperature_logs ALTER COLUMN temperature_log_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.temperature_logs_temperature_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 442 (class 1259 OID 35802)
-- Name: unit_conversions; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.unit_conversions (
    conversion_id integer NOT NULL,
    from_unit_id integer NOT NULL,
    to_unit_id integer NOT NULL,
    conversion_factor numeric(15,6) NOT NULL,
    description text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_conversion_factor CHECK ((conversion_factor > (0)::numeric)),
    CONSTRAINT chk_different_units CHECK ((from_unit_id <> to_unit_id))
);


ALTER TABLE inventory.unit_conversions OWNER TO postgres;

--
-- TOC entry 441 (class 1259 OID 35801)
-- Name: unit_conversions_conversion_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.unit_conversions ALTER COLUMN conversion_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.unit_conversions_conversion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 440 (class 1259 OID 35788)
-- Name: units_of_measure; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.units_of_measure (
    unit_id integer NOT NULL,
    unit_name character varying(50) NOT NULL,
    unit_code character varying(20) NOT NULL,
    unit_type character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_inventory_unit_name CHECK ((length(TRIM(BOTH FROM unit_name)) > 0)),
    CONSTRAINT chk_inventory_unit_type CHECK (((unit_type)::text = ANY ((ARRAY['Weight'::character varying, 'Volume'::character varying, 'Count'::character varying, 'Packaging'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.units_of_measure OWNER TO postgres;

--
-- TOC entry 439 (class 1259 OID 35787)
-- Name: units_of_measure_unit_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.units_of_measure ALTER COLUMN unit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.units_of_measure_unit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 550 (class 1259 OID 37419)
-- Name: vw_inventory_performance; Type: VIEW; Schema: inventory; Owner: postgres
--

CREATE VIEW inventory.vw_inventory_performance AS
 WITH inventory_summary AS (
         SELECT sb.item_id,
            sum(sb.quantity_on_hand) AS total_stock,
            sum(sb.quantity_reserved) AS reserved_stock,
            sum(sb.quantity_available) AS available_stock,
            sum(sb.quantity_on_hand) FILTER (WHERE (sb.storage_location_id = 7)) AS quarantined_stock
           FROM inventory.stock_balances sb
          GROUP BY sb.item_id
        )
 SELECT i.item_id,
    i.item_code,
    i.item_name,
    i.is_active,
    i.minimum_stock_level,
    COALESCE(s.total_stock, (0)::numeric) AS total_stock,
    COALESCE(s.reserved_stock, (0)::numeric) AS reserved_stock,
    COALESCE(s.available_stock, (0)::numeric) AS available_stock,
    COALESCE(s.quarantined_stock, (0)::numeric) AS quarantined_stock,
    GREATEST((i.minimum_stock_level - COALESCE(s.available_stock, (0)::numeric)), (0)::numeric) AS replenishment_quantity,
        CASE
            WHEN (COALESCE(s.available_stock, (0)::numeric) = (0)::numeric) THEN 'OUT OF STOCK'::text
            WHEN (COALESCE(s.available_stock, (0)::numeric) < i.minimum_stock_level) THEN 'LOW STOCK'::text
            ELSE 'HEALTHY'::text
        END AS stock_status
   FROM (inventory.items i
     LEFT JOIN inventory_summary s ON ((s.item_id = i.item_id)))
  WHERE (i.is_active = true);


ALTER VIEW inventory.vw_inventory_performance OWNER TO postgres;

--
-- TOC entry 448 (class 1259 OID 35882)
-- Name: warehouses; Type: TABLE; Schema: inventory; Owner: postgres
--

CREATE TABLE inventory.warehouses (
    warehouse_id integer NOT NULL,
    warehouse_name character varying(100) NOT NULL,
    warehouse_code character varying(30) NOT NULL,
    warehouse_type character varying(30) NOT NULL,
    description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_warehouse_name CHECK ((length(TRIM(BOTH FROM warehouse_name)) > 0)),
    CONSTRAINT chk_warehouse_type CHECK (((warehouse_type)::text = ANY ((ARRAY['Raw Materials'::character varying, 'Finished Goods'::character varying, 'Packaging'::character varying, 'General Storage'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE inventory.warehouses OWNER TO postgres;

--
-- TOC entry 538 (class 1259 OID 37170)
-- Name: vw_inventory_valuation_report; Type: VIEW; Schema: inventory; Owner: postgres
--

CREATE VIEW inventory.vw_inventory_valuation_report AS
 SELECT iv.valuation_reference,
    iv.valuation_date,
    i.item_id,
    i.item_code,
    i.item_name,
    cat.category_name,
    w.warehouse_name,
    sl.location_name,
    iv.quantity_valued,
    u.unit_code,
    iv.unit_cost,
    iv.total_value,
    c.currency_code,
    iv.valuation_method,
    iv.valuation_status
   FROM ((((((inventory.inventory_valuations iv
     JOIN inventory.items i ON ((i.item_id = iv.item_id)))
     JOIN inventory.item_categories cat ON ((cat.category_id = i.category_id)))
     JOIN inventory.storage_locations sl ON ((sl.storage_location_id = iv.storage_location_id)))
     JOIN inventory.warehouses w ON ((w.warehouse_id = sl.warehouse_id)))
     JOIN inventory.units_of_measure u ON ((u.unit_id = i.stock_unit_id)))
     JOIN finance.currencies c ON ((c.currency_id = iv.currency_id)));


ALTER VIEW inventory.vw_inventory_valuation_report OWNER TO postgres;

--
-- TOC entry 539 (class 1259 OID 37175)
-- Name: vw_inventory_valuation_summary; Type: VIEW; Schema: inventory; Owner: postgres
--

CREATE VIEW inventory.vw_inventory_valuation_summary AS
 SELECT count(*) AS total_valued_items,
    sum(total_value) AS total_inventory_value,
    currency_code,
    valuation_method,
    valuation_status
   FROM inventory.vw_inventory_valuation_report
  GROUP BY currency_code, valuation_method, valuation_status;


ALTER VIEW inventory.vw_inventory_valuation_summary OWNER TO postgres;

--
-- TOC entry 516 (class 1259 OID 36960)
-- Name: vw_low_stock; Type: VIEW; Schema: inventory; Owner: postgres
--

CREATE VIEW inventory.vw_low_stock AS
 SELECT item_name,
    item_code,
    minimum_stock_level,
    stock_quantity,
    stock_unit
   FROM ( SELECT i.item_name,
            i.item_code,
            i.minimum_stock_level,
            sb.quantity_available AS stock_quantity,
            u.unit_code AS stock_unit
           FROM ((inventory.items i
             JOIN inventory.stock_balances sb ON ((i.item_id = sb.item_id)))
             JOIN inventory.units_of_measure u ON ((i.stock_unit_id = u.unit_id)))) stock
  WHERE (stock_quantity <= minimum_stock_level);


ALTER VIEW inventory.vw_low_stock OWNER TO postgres;

--
-- TOC entry 515 (class 1259 OID 36955)
-- Name: vw_stock_summary; Type: VIEW; Schema: inventory; Owner: postgres
--

CREATE VIEW inventory.vw_stock_summary AS
 SELECT i.item_name,
    u.unit_code,
    w.warehouse_name,
    sl.location_name,
    sb.quantity_on_hand,
    sb.quantity_reserved,
    sb.quantity_available
   FROM ((((inventory.stock_balances sb
     JOIN inventory.items i ON ((sb.item_id = i.item_id)))
     JOIN inventory.units_of_measure u ON ((i.stock_unit_id = u.unit_id)))
     JOIN inventory.storage_locations sl ON ((sb.storage_location_id = sl.storage_location_id)))
     JOIN inventory.warehouses w ON ((sl.warehouse_id = w.warehouse_id)));


ALTER VIEW inventory.vw_stock_summary OWNER TO postgres;

--
-- TOC entry 447 (class 1259 OID 35881)
-- Name: warehouses_warehouse_id_seq; Type: SEQUENCE; Schema: inventory; Owner: postgres
--

ALTER TABLE inventory.warehouses ALTER COLUMN warehouse_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inventory.warehouses_warehouse_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 530 (class 1259 OID 37091)
-- Name: equipment; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.equipment (
    equipment_id integer NOT NULL,
    equipment_name character varying(150) NOT NULL,
    equipment_code character varying(50) NOT NULL,
    equipment_category character varying(80),
    storage_location_id integer,
    purchase_date date,
    equipment_status character varying(30) DEFAULT 'Operational'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT equipment_equipment_status_check CHECK (((equipment_status)::text = ANY ((ARRAY['Operational'::character varying, 'Under Maintenance'::character varying, 'Out of Service'::character varying, 'Retired'::character varying])::text[])))
);


ALTER TABLE production.equipment OWNER TO postgres;

--
-- TOC entry 529 (class 1259 OID 37090)
-- Name: equipment_equipment_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.equipment ALTER COLUMN equipment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.equipment_equipment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 532 (class 1259 OID 37107)
-- Name: equipment_maintenance; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.equipment_maintenance (
    maintenance_id integer NOT NULL,
    equipment_id integer NOT NULL,
    maintenance_type character varying(50) NOT NULL,
    maintenance_description text,
    maintenance_date date NOT NULL,
    next_maintenance_date date,
    maintenance_cost numeric(12,2) DEFAULT 0,
    maintenance_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    performed_by character varying(150),
    recorded_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT equipment_maintenance_maintenance_status_check CHECK (((maintenance_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE production.equipment_maintenance OWNER TO postgres;

--
-- TOC entry 531 (class 1259 OID 37106)
-- Name: equipment_maintenance_maintenance_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.equipment_maintenance ALTER COLUMN maintenance_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.equipment_maintenance_maintenance_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 524 (class 1259 OID 37031)
-- Name: ingredient_usage; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.ingredient_usage (
    usage_id integer NOT NULL,
    production_order_id integer NOT NULL,
    item_id integer NOT NULL,
    planned_quantity numeric(12,3) NOT NULL,
    actual_quantity numeric(12,3) NOT NULL,
    unit_id integer NOT NULL,
    recorded_by integer,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    CONSTRAINT ingredient_usage_actual_quantity_check CHECK ((actual_quantity >= (0)::numeric)),
    CONSTRAINT ingredient_usage_planned_quantity_check CHECK ((planned_quantity >= (0)::numeric))
);


ALTER TABLE production.ingredient_usage OWNER TO postgres;

--
-- TOC entry 523 (class 1259 OID 37030)
-- Name: ingredient_usage_usage_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.ingredient_usage ALTER COLUMN usage_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.ingredient_usage_usage_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 546 (class 1259 OID 37230)
-- Name: production_batches; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.production_batches (
    production_batch_id integer NOT NULL,
    batch_number character varying(50) NOT NULL,
    production_order_id integer NOT NULL,
    finished_item_id integer NOT NULL,
    recipe_id integer NOT NULL,
    planned_quantity integer NOT NULL,
    actual_quantity integer,
    output_unit_id integer NOT NULL,
    production_supervisor_id integer NOT NULL,
    production_date date NOT NULL,
    production_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_batch_actual_quantity CHECK (((actual_quantity IS NULL) OR (actual_quantity >= 0))),
    CONSTRAINT chk_batch_completion_time CHECK (((completed_at IS NULL) OR (started_at IS NULL) OR (completed_at >= started_at))),
    CONSTRAINT chk_batch_planned_quantity CHECK ((planned_quantity > 0)),
    CONSTRAINT chk_batch_status CHECK (((production_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'On Hold'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE production.production_batches OWNER TO postgres;

--
-- TOC entry 545 (class 1259 OID 37229)
-- Name: production_batches_production_batch_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

CREATE SEQUENCE production.production_batches_production_batch_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE production.production_batches_production_batch_id_seq OWNER TO postgres;

--
-- TOC entry 8684 (class 0 OID 0)
-- Dependencies: 545
-- Name: production_batches_production_batch_id_seq; Type: SEQUENCE OWNED BY; Schema: production; Owner: postgres
--

ALTER SEQUENCE production.production_batches_production_batch_id_seq OWNED BY production.production_batches.production_batch_id;


--
-- TOC entry 522 (class 1259 OID 37009)
-- Name: production_orders; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.production_orders (
    production_order_id integer NOT NULL,
    order_id integer NOT NULL,
    recipe_id integer NOT NULL,
    planned_quantity integer NOT NULL,
    actual_quantity integer,
    production_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    planned_start_date date,
    planned_completion_date date,
    actual_start_date timestamp with time zone,
    actual_completion_date timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT production_orders_actual_quantity_check CHECK ((actual_quantity >= 0)),
    CONSTRAINT production_orders_planned_quantity_check CHECK ((planned_quantity > 0)),
    CONSTRAINT production_orders_production_status_check CHECK (((production_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'On Hold'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE production.production_orders OWNER TO postgres;

--
-- TOC entry 521 (class 1259 OID 37008)
-- Name: production_orders_production_order_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.production_orders ALTER COLUMN production_order_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.production_orders_production_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 528 (class 1259 OID 37070)
-- Name: quality_inspections; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.quality_inspections (
    inspection_id integer NOT NULL,
    production_order_id integer NOT NULL,
    inspection_stage character varying(30) NOT NULL,
    inspection_result character varying(20) NOT NULL,
    findings text,
    corrective_action text,
    inspected_by integer,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    production_batch_id integer,
    quantity_inspected numeric(12,3),
    quantity_passed numeric(12,3),
    quantity_rejected numeric(12,3),
    CONSTRAINT chk_quality_inspection_quantities CHECK ((((quantity_inspected IS NULL) AND (quantity_passed IS NULL) AND (quantity_rejected IS NULL)) OR ((quantity_inspected > (0)::numeric) AND (quantity_passed >= (0)::numeric) AND (quantity_rejected >= (0)::numeric) AND ((quantity_passed + quantity_rejected) <= quantity_inspected)))),
    CONSTRAINT chk_quality_inspection_result_consistency CHECK ((((quantity_inspected IS NULL) AND (quantity_passed IS NULL) AND (quantity_rejected IS NULL)) OR (((inspection_result)::text = 'Pending'::text) AND (quantity_passed = (0)::numeric) AND (quantity_rejected = (0)::numeric)) OR (((inspection_result)::text = 'Passed'::text) AND (quantity_passed > quantity_rejected)) OR (((inspection_result)::text = 'Failed'::text) AND (quantity_rejected >= quantity_passed)))),
    CONSTRAINT quality_inspections_inspection_result_check CHECK (((inspection_result)::text = ANY ((ARRAY['Passed'::character varying, 'Failed'::character varying, 'Pending'::character varying])::text[]))),
    CONSTRAINT quality_inspections_inspection_stage_check CHECK (((inspection_stage)::text = ANY ((ARRAY['Pre-Production'::character varying, 'Post-Production'::character varying, 'Pre-Packaging'::character varying, 'Post-Packaging'::character varying])::text[])))
);


ALTER TABLE production.quality_inspections OWNER TO postgres;

--
-- TOC entry 527 (class 1259 OID 37069)
-- Name: quality_inspections_inspection_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.quality_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.quality_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 520 (class 1259 OID 36985)
-- Name: recipe_ingredients; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.recipe_ingredients (
    recipe_ingredient_id integer NOT NULL,
    recipe_id integer NOT NULL,
    item_id integer NOT NULL,
    quantity_required numeric(12,3) NOT NULL,
    unit_id integer NOT NULL,
    CONSTRAINT recipe_ingredients_quantity_required_check CHECK ((quantity_required > (0)::numeric))
);


ALTER TABLE production.recipe_ingredients OWNER TO postgres;

--
-- TOC entry 519 (class 1259 OID 36984)
-- Name: recipe_ingredients_recipe_ingredient_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.recipe_ingredients ALTER COLUMN recipe_ingredient_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.recipe_ingredients_recipe_ingredient_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 518 (class 1259 OID 36967)
-- Name: recipes; Type: TABLE; Schema: production; Owner: postgres
--

CREATE TABLE production.recipes (
    recipe_id integer NOT NULL,
    meal_id integer,
    recipe_name character varying(150) NOT NULL,
    recipe_version integer DEFAULT 1 NOT NULL,
    preparation_instructions text,
    is_approved boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE production.recipes OWNER TO postgres;

--
-- TOC entry 517 (class 1259 OID 36966)
-- Name: recipes_recipe_id_seq; Type: SEQUENCE; Schema: production; Owner: postgres
--

ALTER TABLE production.recipes ALTER COLUMN recipe_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME production.recipes_recipe_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 526 (class 1259 OID 37063)
-- Name: vw_ingredient_variance; Type: VIEW; Schema: production; Owner: postgres
--

CREATE VIEW production.vw_ingredient_variance AS
 SELECT io.production_order_id,
    i.item_name,
    io.planned_quantity,
    io.actual_quantity,
    io.unit_id,
    (io.actual_quantity - io.planned_quantity) AS quantity_variance
   FROM (production.ingredient_usage io
     JOIN inventory.items i ON ((io.item_id = i.item_id)));


ALTER VIEW production.vw_ingredient_variance OWNER TO postgres;

--
-- TOC entry 537 (class 1259 OID 37165)
-- Name: vw_management_production_report; Type: VIEW; Schema: production; Owner: postgres
--

CREATE VIEW production.vw_management_production_report AS
 SELECT po.production_order_id,
    co.order_reference,
    r.recipe_name,
    po.planned_quantity,
    po.actual_quantity,
    po.production_status,
    (po.actual_quantity - po.planned_quantity) AS quantity_variance,
    po.actual_completion_date
   FROM ((production.production_orders po
     JOIN sales.customer_orders co ON ((co.order_id = po.order_id)))
     JOIN production.recipes r ON ((r.recipe_id = po.recipe_id)));


ALTER VIEW production.vw_management_production_report OWNER TO postgres;

--
-- TOC entry 549 (class 1259 OID 37414)
-- Name: vw_production_quality_performance; Type: VIEW; Schema: production; Owner: postgres
--

CREATE VIEW production.vw_production_quality_performance AS
 WITH quality_summary AS (
         SELECT quality_inspections.production_batch_id,
            count(quality_inspections.inspection_id) AS inspection_count,
            sum(quality_inspections.quantity_inspected) AS total_inspected,
            sum(quality_inspections.quantity_passed) AS total_passed,
            sum(quality_inspections.quantity_rejected) AS total_rejected
           FROM production.quality_inspections
          GROUP BY quality_inspections.production_batch_id
        ), release_summary AS (
         SELECT quality_releases.production_batch_id,
            sum(
                CASE
                    WHEN ((quality_releases.release_status)::text = 'Released'::text) THEN quality_releases.requested_quantity
                    ELSE (0)::numeric
                END) AS total_released,
            count(*) FILTER (WHERE ((quality_releases.release_status)::text = 'Pending'::text)) AS pending_release_requests
           FROM inventory.quality_releases
          GROUP BY quality_releases.production_batch_id
        ), storage_summary AS (
         SELECT sb.production_batch_id,
            sum(
                CASE
                    WHEN (bs.storage_location_id = 7) THEN bs.quantity_stored
                    ELSE (0)::numeric
                END) AS quarantined_quantity,
            sum(
                CASE
                    WHEN (bs.storage_location_id = 3) THEN bs.quantity_stored
                    ELSE (0)::numeric
                END) AS usable_storage_quantity
           FROM (inventory.stock_batches sb
             JOIN inventory.batch_storage bs ON ((bs.batch_id = sb.batch_id)))
          GROUP BY sb.production_batch_id
        )
 SELECT pb.production_batch_id,
    pb.batch_number,
    pb.production_status,
    pb.actual_quantity AS quantity_produced,
    COALESCE(qs.inspection_count, (0)::bigint) AS inspection_count,
    COALESCE(qs.total_inspected, (0)::numeric) AS quantity_inspected,
    COALESCE(qs.total_passed, (0)::numeric) AS quantity_passed,
    COALESCE(qs.total_rejected, (0)::numeric) AS quantity_rejected,
    COALESCE(rs.total_released, (0)::numeric) AS quantity_released,
    COALESCE(rs.pending_release_requests, (0)::bigint) AS pending_release_requests,
    COALESCE(ss.quarantined_quantity, (0)::numeric) AS quantity_in_quarantine,
    COALESCE(ss.usable_storage_quantity, (0)::numeric) AS quantity_in_usable_storage
   FROM (((production.production_batches pb
     LEFT JOIN quality_summary qs ON ((qs.production_batch_id = pb.production_batch_id)))
     LEFT JOIN release_summary rs ON ((rs.production_batch_id = pb.production_batch_id)))
     LEFT JOIN storage_summary ss ON ((ss.production_batch_id = pb.production_batch_id)));


ALTER VIEW production.vw_production_quality_performance OWNER TO postgres;

--
-- TOC entry 525 (class 1259 OID 37059)
-- Name: vw_production_summary; Type: VIEW; Schema: production; Owner: postgres
--

CREATE VIEW production.vw_production_summary AS
 SELECT production_order_id,
    order_id,
    planned_quantity,
    actual_quantity,
    production_status,
    (actual_quantity - planned_quantity) AS quantity_variance,
    planned_start_date,
    planned_completion_date
   FROM production.production_orders;


ALTER VIEW production.vw_production_summary OWNER TO postgres;

--
-- TOC entry 242 (class 1259 OID 32991)
-- Name: customer_addresses; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_addresses (
    address_id integer NOT NULL,
    customer_id integer NOT NULL,
    address_label character varying(50),
    contact_person character varying(150),
    contact_phone character varying(20),
    address_line text NOT NULL,
    city character varying(100) NOT NULL,
    state character varying(100),
    country character varying(100) DEFAULT 'Nigeria'::character varying NOT NULL,
    delivery_instructions text,
    is_default boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    CONSTRAINT chk_address_city CHECK ((length(TRIM(BOTH FROM city)) > 0)),
    CONSTRAINT chk_address_line CHECK ((length(TRIM(BOTH FROM address_line)) > 0))
);


ALTER TABLE sales.customer_addresses OWNER TO postgres;

--
-- TOC entry 241 (class 1259 OID 32990)
-- Name: customer_addresses_address_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_addresses ALTER COLUMN address_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_addresses_address_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 268 (class 1259 OID 33311)
-- Name: customer_communications; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_communications (
    communication_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    communication_channel character varying(20) NOT NULL,
    communication_direction character varying(10) NOT NULL,
    communication_subject character varying(150),
    communication_summary text NOT NULL,
    communicated_by integer NOT NULL,
    communication_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    follow_up_required boolean DEFAULT false NOT NULL,
    follow_up_date date,
    CONSTRAINT chk_communication_channel CHECK (((communication_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_communication_direction CHECK (((communication_direction)::text = ANY ((ARRAY['Incoming'::character varying, 'Outgoing'::character varying])::text[]))),
    CONSTRAINT chk_communication_summary CHECK ((length(TRIM(BOTH FROM communication_summary)) > 0))
);


ALTER TABLE sales.customer_communications OWNER TO postgres;

--
-- TOC entry 267 (class 1259 OID 33310)
-- Name: customer_communications_communication_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_communications ALTER COLUMN communication_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_communications_communication_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 264 (class 1259 OID 33251)
-- Name: customer_complaints; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_complaints (
    complaint_id integer NOT NULL,
    order_id integer NOT NULL,
    customer_id integer NOT NULL,
    complaint_category character varying(40) NOT NULL,
    complaint_description text NOT NULL,
    complaint_status character varying(20) DEFAULT 'Open'::character varying NOT NULL,
    received_by integer NOT NULL,
    assigned_to integer,
    resolution_details text,
    received_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resolved_at timestamp with time zone,
    CONSTRAINT chk_complaint_category CHECK (((complaint_category)::text = ANY ((ARRAY['Meal Quality'::character varying, 'Packaging'::character varying, 'Quantity'::character varying, 'Delivery'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_complaint_description CHECK ((length(TRIM(BOTH FROM complaint_description)) > 0)),
    CONSTRAINT chk_complaint_status CHECK (((complaint_status)::text = ANY ((ARRAY['Open'::character varying, 'Under Investigation'::character varying, 'Resolved'::character varying, 'Closed'::character varying])::text[])))
);


ALTER TABLE sales.customer_complaints OWNER TO postgres;

--
-- TOC entry 263 (class 1259 OID 33250)
-- Name: customer_complaints_complaint_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_complaints ALTER COLUMN complaint_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_complaints_complaint_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 240 (class 1259 OID 32969)
-- Name: customer_contacts; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_contacts (
    contact_id integer NOT NULL,
    customer_id integer NOT NULL,
    contact_type character varying(20) DEFAULT 'Phone'::character varying NOT NULL,
    contact_value character varying(150) NOT NULL,
    is_primary boolean DEFAULT false NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by integer,
    CONSTRAINT chk_contact_type CHECK (((contact_type)::text = ANY ((ARRAY['Phone'::character varying, 'Email'::character varying, 'WhatsApp'::character varying])::text[]))),
    CONSTRAINT chk_contact_value CHECK ((length(TRIM(BOTH FROM contact_value)) > 0))
);


ALTER TABLE sales.customer_contacts OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 32968)
-- Name: customer_contacts_contact_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_contacts ALTER COLUMN contact_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_contacts_contact_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 266 (class 1259 OID 33284)
-- Name: customer_feedback; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_feedback (
    feedback_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    feedback_channel character varying(20) NOT NULL,
    rating integer,
    feedback_comments text,
    received_by integer,
    feedback_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_feedback_channel CHECK (((feedback_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying])::text[]))),
    CONSTRAINT chk_feedback_rating CHECK (((rating IS NULL) OR ((rating >= 1) AND (rating <= 5))))
);


ALTER TABLE sales.customer_feedback OWNER TO postgres;

--
-- TOC entry 265 (class 1259 OID 33283)
-- Name: customer_feedback_feedback_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_feedback ALTER COLUMN feedback_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_feedback_feedback_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 270 (class 1259 OID 33339)
-- Name: customer_follow_ups; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.customer_follow_ups (
    follow_up_id integer NOT NULL,
    customer_id integer NOT NULL,
    order_id integer,
    communication_id integer,
    follow_up_subject character varying(150) NOT NULL,
    follow_up_details text,
    assigned_to integer NOT NULL,
    due_date timestamp with time zone NOT NULL,
    follow_up_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    completed_at timestamp with time zone,
    completion_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_follow_up_status CHECK (((follow_up_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_follow_up_subject CHECK ((length(TRIM(BOTH FROM follow_up_subject)) > 0))
);


ALTER TABLE sales.customer_follow_ups OWNER TO postgres;

--
-- TOC entry 269 (class 1259 OID 33338)
-- Name: customer_follow_ups_follow_up_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_follow_ups ALTER COLUMN follow_up_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_follow_ups_follow_up_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 243 (class 1259 OID 33015)
-- Name: customer_orders_order_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customer_orders ALTER COLUMN order_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customer_orders_order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 237 (class 1259 OID 32945)
-- Name: customers_customer_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.customers ALTER COLUMN customer_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.customers_customer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 278 (class 1259 OID 33443)
-- Name: delivery_attempts; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.delivery_attempts (
    delivery_attempt_id integer NOT NULL,
    delivery_id integer NOT NULL,
    attempt_number integer NOT NULL,
    attempt_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    attempt_status character varying(30) NOT NULL,
    failure_reason text,
    handled_by integer,
    next_action character varying(30),
    next_action_date date,
    attempt_notes text,
    CONSTRAINT chk_delivery_attempt_number CHECK ((attempt_number > 0)),
    CONSTRAINT chk_delivery_attempt_status CHECK (((attempt_status)::text = ANY ((ARRAY['Successful'::character varying, 'Failed'::character varying, 'Customer Unavailable'::character varying, 'Customer Unreachable'::character varying, 'Rescheduled'::character varying])::text[])))
);


ALTER TABLE sales.delivery_attempts OWNER TO postgres;

--
-- TOC entry 277 (class 1259 OID 33442)
-- Name: delivery_attempts_delivery_attempt_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.delivery_attempts ALTER COLUMN delivery_attempt_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_attempts_delivery_attempt_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 282 (class 1259 OID 33498)
-- Name: delivery_confirmations; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.delivery_confirmations (
    confirmation_id integer NOT NULL,
    delivery_id integer NOT NULL,
    confirmation_source character varying(20) NOT NULL,
    confirmed_by_name character varying(150),
    confirmation_reference character varying(150),
    confirmation_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    confirmation_notes text,
    recorded_by integer NOT NULL,
    CONSTRAINT chk_delivery_confirmation_source CHECK (((confirmation_source)::text = ANY ((ARRAY['Carrier'::character varying, 'Customer'::character varying])::text[])))
);


ALTER TABLE sales.delivery_confirmations OWNER TO postgres;

--
-- TOC entry 281 (class 1259 OID 33497)
-- Name: delivery_confirmations_confirmation_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.delivery_confirmations ALTER COLUMN confirmation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_confirmations_confirmation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 284 (class 1259 OID 33518)
-- Name: delivery_expenses; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.delivery_expenses (
    delivery_expense_id integer NOT NULL,
    delivery_id integer NOT NULL,
    expense_description character varying(200) NOT NULL,
    expense_category character varying(40) NOT NULL,
    expense_amount numeric(12,2) NOT NULL,
    expense_date date DEFAULT CURRENT_DATE NOT NULL,
    recorded_by integer NOT NULL,
    expense_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_expense_amount CHECK ((expense_amount > (0)::numeric)),
    CONSTRAINT chk_delivery_expense_category CHECK (((expense_category)::text = ANY ((ARRAY['Cargo Charges'::character varying, 'Insulated Packaging'::character varying, 'Ice Packs'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_delivery_expense_description CHECK ((length(TRIM(BOTH FROM expense_description)) > 0))
);


ALTER TABLE sales.delivery_expenses OWNER TO postgres;

--
-- TOC entry 283 (class 1259 OID 33517)
-- Name: delivery_expenses_delivery_expense_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.delivery_expenses ALTER COLUMN delivery_expense_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_expenses_delivery_expense_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 286 (class 1259 OID 33541)
-- Name: delivery_packaging; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.delivery_packaging (
    delivery_packaging_id integer NOT NULL,
    delivery_id integer NOT NULL,
    packaging_description character varying(150) NOT NULL,
    packaging_category character varying(40) NOT NULL,
    quantity_used numeric(12,3) NOT NULL,
    unit_of_measure character varying(20) NOT NULL,
    unit_cost numeric(12,2) DEFAULT 0 NOT NULL,
    total_cost numeric(14,2) GENERATED ALWAYS AS ((quantity_used * unit_cost)) STORED,
    recorded_by integer NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_packaging_category CHECK (((packaging_category)::text = ANY ((ARRAY['Insulated Pack'::character varying, 'Ice Pack'::character varying, 'Carton'::character varying, 'Nylon'::character varying, 'Label'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_delivery_packaging_cost CHECK ((unit_cost >= (0)::numeric)),
    CONSTRAINT chk_delivery_packaging_description CHECK ((length(TRIM(BOTH FROM packaging_description)) > 0)),
    CONSTRAINT chk_delivery_packaging_quantity CHECK ((quantity_used > (0)::numeric))
);


ALTER TABLE sales.delivery_packaging OWNER TO postgres;

--
-- TOC entry 285 (class 1259 OID 33540)
-- Name: delivery_packaging_delivery_packaging_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.delivery_packaging ALTER COLUMN delivery_packaging_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_packaging_delivery_packaging_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 288 (class 1259 OID 33564)
-- Name: delivery_status_history; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.delivery_status_history (
    delivery_status_history_id integer NOT NULL,
    delivery_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    status_reason text,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_history_status CHECK (((new_status)::text = ANY ((ARRAY['Pending'::character varying, 'Ready for Dispatch'::character varying, 'Dispatched'::character varying, 'In Transit'::character varying, 'Delivered'::character varying, 'Failed'::character varying, 'Returned'::character varying, 'Redelivery Required'::character varying])::text[])))
);


ALTER TABLE sales.delivery_status_history OWNER TO postgres;

--
-- TOC entry 287 (class 1259 OID 33563)
-- Name: delivery_status_history_delivery_status_history_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.delivery_status_history ALTER COLUMN delivery_status_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.delivery_status_history_delivery_status_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 246 (class 1259 OID 33048)
-- Name: meals; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.meals (
    meal_id integer NOT NULL,
    meal_name character varying(150) NOT NULL,
    meal_category character varying(50) NOT NULL,
    description text,
    is_customizable boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_meal_category CHECK ((length(TRIM(BOTH FROM meal_category)) > 0)),
    CONSTRAINT chk_meal_name CHECK ((length(TRIM(BOTH FROM meal_name)) > 0))
);


ALTER TABLE sales.meals OWNER TO postgres;

--
-- TOC entry 245 (class 1259 OID 33047)
-- Name: meals_meal_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.meals ALTER COLUMN meal_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.meals_meal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 296 (class 1259 OID 33668)
-- Name: order_approvals; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_approvals (
    approval_id integer NOT NULL,
    order_id integer NOT NULL,
    approval_type character varying(40) NOT NULL,
    requested_by integer NOT NULL,
    approver_id integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    request_reason text NOT NULL,
    approval_comments text,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    decided_at timestamp with time zone,
    CONSTRAINT chk_order_approval_reason CHECK ((length(TRIM(BOTH FROM request_reason)) > 0)),
    CONSTRAINT chk_order_approval_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_order_approval_type CHECK (((approval_type)::text = ANY ((ARRAY['Order Confirmation'::character varying, 'Modification'::character varying, 'Cancellation'::character varying, 'Price Adjustment'::character varying, 'Special Request'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE sales.order_approvals OWNER TO postgres;

--
-- TOC entry 295 (class 1259 OID 33667)
-- Name: order_approvals_approval_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_approvals ALTER COLUMN approval_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_approvals_approval_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 294 (class 1259 OID 33636)
-- Name: order_assignments; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_assignments (
    assignment_id integer NOT NULL,
    order_id integer NOT NULL,
    department_id integer NOT NULL,
    assigned_employee_id integer,
    assigned_by integer NOT NULL,
    task_description text NOT NULL,
    assignment_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    due_date timestamp with time zone,
    completed_at timestamp with time zone,
    completion_notes text,
    CONSTRAINT chk_order_assignment_status CHECK (((assignment_status)::text = ANY ((ARRAY['Pending'::character varying, 'In Progress'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[]))),
    CONSTRAINT chk_order_assignment_task CHECK ((length(TRIM(BOTH FROM task_description)) > 0))
);


ALTER TABLE sales.order_assignments OWNER TO postgres;

--
-- TOC entry 293 (class 1259 OID 33635)
-- Name: order_assignments_assignment_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_assignments ALTER COLUMN assignment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_assignments_assignment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 272 (class 1259 OID 33371)
-- Name: order_audit_log; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_audit_log (
    audit_id integer NOT NULL,
    order_id integer NOT NULL,
    action_type character varying(30) NOT NULL,
    field_name character varying(100),
    old_value text,
    new_value text,
    change_reason text NOT NULL,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    modification_id integer,
    CONSTRAINT chk_order_audit_action CHECK (((action_type)::text = ANY ((ARRAY['Created'::character varying, 'Updated'::character varying, 'Cancelled'::character varying, 'Restored'::character varying])::text[]))),
    CONSTRAINT chk_order_audit_reason CHECK ((length(TRIM(BOTH FROM change_reason)) > 0))
);


ALTER TABLE sales.order_audit_log OWNER TO postgres;

--
-- TOC entry 271 (class 1259 OID 33370)
-- Name: order_audit_log_audit_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_audit_log ALTER COLUMN audit_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_audit_log_audit_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 258 (class 1259 OID 33176)
-- Name: order_cancellations; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_cancellations (
    cancellation_id integer NOT NULL,
    order_id integer NOT NULL,
    cancellation_reason text NOT NULL,
    requested_by integer NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    approved_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approval_date timestamp with time zone,
    approval_comments text,
    CONSTRAINT chk_cancellation_reason CHECK ((length(TRIM(BOTH FROM cancellation_reason)) > 0)),
    CONSTRAINT chk_cancellation_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying])::text[])))
);


ALTER TABLE sales.order_cancellations OWNER TO postgres;

--
-- TOC entry 257 (class 1259 OID 33175)
-- Name: order_cancellations_cancellation_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_cancellations ALTER COLUMN cancellation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_cancellations_cancellation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 260 (class 1259 OID 33205)
-- Name: order_confirmations; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_confirmations (
    confirmation_id integer NOT NULL,
    order_id integer NOT NULL,
    confirmed_by integer NOT NULL,
    confirmation_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    confirmed_total numeric(14,2),
    confirmation_notes text,
    confirmed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_confirmation_status CHECK (((confirmation_status)::text = ANY ((ARRAY['Pending'::character varying, 'Confirmed'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_confirmed_total CHECK (((confirmed_total IS NULL) OR (confirmed_total >= (0)::numeric)))
);


ALTER TABLE sales.order_confirmations OWNER TO postgres;

--
-- TOC entry 259 (class 1259 OID 33204)
-- Name: order_confirmations_confirmation_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_confirmations ALTER COLUMN confirmation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_confirmations_confirmation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 276 (class 1259 OID 33415)
-- Name: order_deliveries; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_deliveries (
    delivery_id integer NOT NULL,
    order_id integer NOT NULL,
    carrier_name character varying(150),
    carrier_reference character varying(100),
    dispatch_date timestamp with time zone,
    expected_delivery_date date,
    actual_delivery_date timestamp with time zone,
    delivery_status character varying(30) DEFAULT 'Pending'::character varying NOT NULL,
    verified_by integer,
    authorised_by integer,
    carrier_confirmation boolean DEFAULT false NOT NULL,
    customer_confirmation boolean DEFAULT false NOT NULL,
    delivery_notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_delivery_status CHECK (((delivery_status)::text = ANY ((ARRAY['Pending'::character varying, 'Ready for Dispatch'::character varying, 'Dispatched'::character varying, 'In Transit'::character varying, 'Delivered'::character varying, 'Failed'::character varying, 'Returned'::character varying, 'Redelivery Required'::character varying])::text[])))
);


ALTER TABLE sales.order_deliveries OWNER TO postgres;

--
-- TOC entry 275 (class 1259 OID 33414)
-- Name: order_deliveries_delivery_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_deliveries ALTER COLUMN delivery_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_deliveries_delivery_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 252 (class 1259 OID 33108)
-- Name: order_delivery_addresses; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_delivery_addresses (
    order_delivery_address_id integer NOT NULL,
    order_id integer NOT NULL,
    address_label character varying(50),
    contact_person character varying(150),
    contact_phone character varying(20),
    address_line text NOT NULL,
    city character varying(100) NOT NULL,
    state character varying(100),
    country character varying(100) NOT NULL,
    delivery_instructions text,
    captured_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_delivery_address CHECK ((length(TRIM(BOTH FROM address_line)) > 0)),
    CONSTRAINT chk_order_delivery_city CHECK ((length(TRIM(BOTH FROM city)) > 0))
);


ALTER TABLE sales.order_delivery_addresses OWNER TO postgres;

--
-- TOC entry 251 (class 1259 OID 33107)
-- Name: order_delivery_addresses_order_delivery_address_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_delivery_addresses ALTER COLUMN order_delivery_address_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_delivery_addresses_order_delivery_address_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 274 (class 1259 OID 33392)
-- Name: order_documents; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_documents (
    document_id integer NOT NULL,
    order_id integer NOT NULL,
    document_name character varying(200) NOT NULL,
    document_type character varying(40) NOT NULL,
    file_location text NOT NULL,
    uploaded_by integer NOT NULL,
    uploaded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    document_description text,
    is_active boolean DEFAULT true NOT NULL,
    CONSTRAINT chk_order_document_location CHECK ((length(TRIM(BOTH FROM file_location)) > 0)),
    CONSTRAINT chk_order_document_name CHECK ((length(TRIM(BOTH FROM document_name)) > 0)),
    CONSTRAINT chk_order_document_type CHECK (((document_type)::text = ANY ((ARRAY['Customer Instruction'::character varying, 'Payment Evidence'::character varying, 'Delivery Document'::character varying, 'Order Specification'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE sales.order_documents OWNER TO postgres;

--
-- TOC entry 273 (class 1259 OID 33391)
-- Name: order_documents_document_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_documents ALTER COLUMN document_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_documents_document_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 290 (class 1259 OID 33584)
-- Name: order_internal_notes; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_internal_notes (
    note_id integer NOT NULL,
    order_id integer NOT NULL,
    note_category character varying(40) NOT NULL,
    note_content text NOT NULL,
    created_by integer NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    is_confidential boolean DEFAULT false NOT NULL,
    CONSTRAINT chk_order_note_category CHECK (((note_category)::text = ANY ((ARRAY['Production'::character varying, 'Customer Service'::character varying, 'Finance'::character varying, 'Quality Control'::character varying, 'Inventory'::character varying, 'Dispatch'::character varying, 'Management'::character varying, 'Other'::character varying])::text[]))),
    CONSTRAINT chk_order_note_content CHECK ((length(TRIM(BOTH FROM note_content)) > 0))
);


ALTER TABLE sales.order_internal_notes OWNER TO postgres;

--
-- TOC entry 289 (class 1259 OID 33583)
-- Name: order_internal_notes_note_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_internal_notes ALTER COLUMN note_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_internal_notes_note_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 250 (class 1259 OID 33084)
-- Name: order_item_customisations; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_item_customisations (
    customisation_id integer NOT NULL,
    order_item_id integer NOT NULL,
    customisation_description text NOT NULL,
    additional_quantity numeric(12,3) DEFAULT 0 NOT NULL,
    additional_unit character varying(20),
    additional_price numeric(12,2) DEFAULT 0 NOT NULL,
    approved_by integer,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_customisation_description CHECK ((length(TRIM(BOTH FROM customisation_description)) > 0)),
    CONSTRAINT chk_customisation_price CHECK ((additional_price >= (0)::numeric)),
    CONSTRAINT chk_customisation_quantity CHECK ((additional_quantity >= (0)::numeric))
);


ALTER TABLE sales.order_item_customisations OWNER TO postgres;

--
-- TOC entry 249 (class 1259 OID 33083)
-- Name: order_item_customisations_customisation_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_item_customisations ALTER COLUMN customisation_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_item_customisations_customisation_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 247 (class 1259 OID 33061)
-- Name: order_items_order_item_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_items ALTER COLUMN order_item_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_items_order_item_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 256 (class 1259 OID 33146)
-- Name: order_modification_requests; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_modification_requests (
    modification_id integer NOT NULL,
    order_id integer NOT NULL,
    requested_by_customer boolean DEFAULT true NOT NULL,
    modification_description text NOT NULL,
    additional_amount numeric(12,2) DEFAULT 0 NOT NULL,
    approval_status character varying(20) DEFAULT 'Pending'::character varying NOT NULL,
    requested_by_employee integer NOT NULL,
    reviewed_by integer,
    request_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    review_date timestamp with time zone,
    review_comments text,
    approved_fields jsonb,
    CONSTRAINT chk_modification_amount CHECK ((additional_amount >= (0)::numeric)),
    CONSTRAINT chk_modification_approved_fields CHECK (((approved_fields IS NULL) OR ((jsonb_typeof(approved_fields) = 'array'::text) AND (approved_fields <> '[]'::jsonb)))),
    CONSTRAINT chk_modification_description CHECK ((length(TRIM(BOTH FROM modification_description)) > 0)),
    CONSTRAINT chk_modification_status CHECK (((approval_status)::text = ANY ((ARRAY['Pending'::character varying, 'Approved'::character varying, 'Rejected'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE sales.order_modification_requests OWNER TO postgres;

--
-- TOC entry 255 (class 1259 OID 33145)
-- Name: order_modification_requests_modification_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_modification_requests ALTER COLUMN modification_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_modification_requests_modification_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 262 (class 1259 OID 33229)
-- Name: order_price_adjustments; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_price_adjustments (
    adjustment_id integer NOT NULL,
    order_id integer NOT NULL,
    adjustment_type character varying(30) NOT NULL,
    adjustment_description text NOT NULL,
    adjustment_amount numeric(12,2) NOT NULL,
    approved_by integer NOT NULL,
    adjustment_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_adjustment_amount CHECK ((adjustment_amount >= (0)::numeric)),
    CONSTRAINT chk_adjustment_description CHECK ((length(TRIM(BOTH FROM adjustment_description)) > 0)),
    CONSTRAINT chk_adjustment_type CHECK (((adjustment_type)::text = ANY ((ARRAY['Additional Charge'::character varying, 'Discount'::character varying, 'Correction'::character varying])::text[])))
);


ALTER TABLE sales.order_price_adjustments OWNER TO postgres;

--
-- TOC entry 261 (class 1259 OID 33228)
-- Name: order_price_adjustments_adjustment_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_price_adjustments ALTER COLUMN adjustment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_price_adjustments_adjustment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 292 (class 1259 OID 33607)
-- Name: order_priorities; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_priorities (
    priority_id integer NOT NULL,
    order_id integer NOT NULL,
    priority_level character varying(20) DEFAULT 'Normal'::character varying NOT NULL,
    priority_reason text NOT NULL,
    assigned_by integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reviewed_by integer,
    review_date timestamp with time zone,
    CONSTRAINT chk_order_priority_level CHECK (((priority_level)::text = ANY ((ARRAY['Low'::character varying, 'Normal'::character varying, 'High'::character varying, 'Urgent'::character varying])::text[]))),
    CONSTRAINT chk_order_priority_reason CHECK ((length(TRIM(BOTH FROM priority_reason)) > 0))
);


ALTER TABLE sales.order_priorities OWNER TO postgres;

--
-- TOC entry 291 (class 1259 OID 33606)
-- Name: order_priorities_priority_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_priorities ALTER COLUMN priority_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_priorities_priority_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 302 (class 1259 OID 33734)
-- Name: order_sources; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_sources (
    order_source_id integer NOT NULL,
    order_id integer NOT NULL,
    source_channel character varying(30) NOT NULL,
    referral_details character varying(200),
    recorded_by integer NOT NULL,
    recorded_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_source_channel CHECK (((source_channel)::text = ANY ((ARRAY['WhatsApp'::character varying, 'Phone'::character varying, 'Referral'::character varying, 'Repeat Customer'::character varying, 'Other'::character varying])::text[])))
);


ALTER TABLE sales.order_sources OWNER TO postgres;

--
-- TOC entry 301 (class 1259 OID 33733)
-- Name: order_sources_order_source_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_sources ALTER COLUMN order_source_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_sources_order_source_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 254 (class 1259 OID 33126)
-- Name: order_status_history; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_status_history (
    status_history_id integer NOT NULL,
    order_id integer NOT NULL,
    previous_status character varying(30),
    new_status character varying(30) NOT NULL,
    change_reason text,
    changed_by integer NOT NULL,
    changed_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_history_status CHECK (((new_status)::text = ANY ((ARRAY['Pending'::character varying, 'Under Review'::character varying, 'Confirmed'::character varying, 'Awaiting Payment'::character varying, 'Ready for Production'::character varying, 'In Production'::character varying, 'Completed'::character varying, 'Cancelled'::character varying])::text[])))
);


ALTER TABLE sales.order_status_history OWNER TO postgres;

--
-- TOC entry 253 (class 1259 OID 33125)
-- Name: order_status_history_status_history_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_status_history ALTER COLUMN status_history_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_status_history_status_history_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 300 (class 1259 OID 33710)
-- Name: order_tag_assignments; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_tag_assignments (
    order_tag_assignment_id integer NOT NULL,
    order_id integer NOT NULL,
    tag_id integer NOT NULL,
    assigned_by integer NOT NULL,
    assigned_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE sales.order_tag_assignments OWNER TO postgres;

--
-- TOC entry 299 (class 1259 OID 33709)
-- Name: order_tag_assignments_order_tag_assignment_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_tag_assignments ALTER COLUMN order_tag_assignment_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_tag_assignments_order_tag_assignment_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 298 (class 1259 OID 33696)
-- Name: order_tags; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.order_tags (
    tag_id integer NOT NULL,
    tag_name character varying(80) NOT NULL,
    tag_description text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT chk_order_tag_name CHECK ((length(TRIM(BOTH FROM tag_name)) > 0))
);


ALTER TABLE sales.order_tags OWNER TO postgres;

--
-- TOC entry 297 (class 1259 OID 33695)
-- Name: order_tags_tag_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.order_tags ALTER COLUMN tag_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.order_tags_tag_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 280 (class 1259 OID 33466)
-- Name: returned_meal_inspections; Type: TABLE; Schema: sales; Owner: postgres
--

CREATE TABLE sales.returned_meal_inspections (
    inspection_id integer NOT NULL,
    delivery_id integer NOT NULL,
    inspected_by_qc integer NOT NULL,
    inspected_by_storekeeper integer NOT NULL,
    inspection_date timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    product_condition text NOT NULL,
    temperature_record numeric(5,2),
    inspection_result character varying(30) NOT NULL,
    management_decision character varying(30),
    decision_by integer,
    decision_date timestamp with time zone,
    inspection_notes text,
    CONSTRAINT chk_return_inspection_result CHECK (((inspection_result)::text = ANY ((ARRAY['Acceptable'::character varying, 'Damaged'::character varying, 'Temperature Concern'::character varying, 'Expired'::character varying, 'Rejected'::character varying])::text[]))),
    CONSTRAINT chk_return_management_decision CHECK (((management_decision IS NULL) OR ((management_decision)::text = ANY ((ARRAY['Return to Stock'::character varying, 'Dispose'::character varying, 'Further Investigation'::character varying, 'Other'::character varying])::text[])))),
    CONSTRAINT chk_return_product_condition CHECK ((length(TRIM(BOTH FROM product_condition)) > 0))
);


ALTER TABLE sales.returned_meal_inspections OWNER TO postgres;

--
-- TOC entry 279 (class 1259 OID 33465)
-- Name: returned_meal_inspections_inspection_id_seq; Type: SEQUENCE; Schema: sales; Owner: postgres
--

ALTER TABLE sales.returned_meal_inspections ALTER COLUMN inspection_id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME sales.returned_meal_inspections_inspection_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 6276 (class 2604 OID 38049)
-- Name: approval_authorities authority_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities ALTER COLUMN authority_id SET DEFAULT nextval('finance.approval_authorities_authority_id_seq'::regclass);


--
-- TOC entry 6243 (class 2604 OID 37608)
-- Name: bank_reconciliation_exceptions exception_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions ALTER COLUMN exception_id SET DEFAULT nextval('finance.bank_reconciliation_exceptions_exception_id_seq'::regclass);


--
-- TOC entry 6260 (class 2604 OID 37851)
-- Name: bank_reconciliation_match_history match_history_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_match_history ALTER COLUMN match_history_id SET DEFAULT nextval('finance.bank_reconciliation_match_history_match_history_id_seq'::regclass);


--
-- TOC entry 6246 (class 2604 OID 37653)
-- Name: bank_reconciliation_matches reconciliation_match_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches ALTER COLUMN reconciliation_match_id SET DEFAULT nextval('finance.bank_reconciliation_matches_reconciliation_match_id_seq'::regclass);


--
-- TOC entry 6258 (class 2604 OID 37791)
-- Name: bank_statement_closure_cycles closure_cycle_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles ALTER COLUMN closure_cycle_id SET DEFAULT nextval('finance.bank_statement_closure_cycles_closure_cycle_id_seq'::regclass);


--
-- TOC entry 6249 (class 2604 OID 37696)
-- Name: bank_statement_closures closure_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closures ALTER COLUMN closure_id SET DEFAULT nextval('finance.bank_statement_closures_closure_id_seq'::regclass);


--
-- TOC entry 6252 (class 2604 OID 37720)
-- Name: bank_statement_reopenings reopening_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings ALTER COLUMN reopening_id SET DEFAULT nextval('finance.bank_statement_reopenings_reopening_id_seq'::regclass);


--
-- TOC entry 6240 (class 2604 OID 37582)
-- Name: bank_statement_transactions bank_transaction_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_transactions ALTER COLUMN bank_transaction_id SET DEFAULT nextval('finance.bank_statement_transactions_bank_transaction_id_seq'::regclass);


--
-- TOC entry 6255 (class 2604 OID 37753)
-- Name: bank_transaction_corrections correction_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections ALTER COLUMN correction_id SET DEFAULT nextval('finance.bank_transaction_corrections_correction_id_seq'::regclass);


--
-- TOC entry 6289 (class 2604 OID 38197)
-- Name: customer_payment_status_history history_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history ALTER COLUMN history_id SET DEFAULT nextval('finance.customer_payment_status_history_history_id_seq'::regclass);


--
-- TOC entry 6273 (class 2604 OID 38006)
-- Name: financial_period_approvals period_approval_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals ALTER COLUMN period_approval_id SET DEFAULT nextval('finance.financial_period_approvals_period_approval_id_seq'::regclass);


--
-- TOC entry 6262 (class 2604 OID 37908)
-- Name: financial_period_closures period_closure_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures ALTER COLUMN period_closure_id SET DEFAULT nextval('finance.financial_period_closures_period_closure_id_seq'::regclass);


--
-- TOC entry 6269 (class 2604 OID 37966)
-- Name: financial_period_control_templates template_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_control_templates ALTER COLUMN template_id SET DEFAULT nextval('finance.financial_period_control_templates_template_id_seq'::regclass);


--
-- TOC entry 6286 (class 2604 OID 38134)
-- Name: financial_period_follow_up_history history_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history ALTER COLUMN history_id SET DEFAULT nextval('finance.financial_period_follow_up_history_history_id_seq'::regclass);


--
-- TOC entry 6281 (class 2604 OID 38086)
-- Name: financial_period_follow_ups follow_up_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups ALTER COLUMN follow_up_id SET DEFAULT nextval('finance.financial_period_follow_ups_follow_up_id_seq'::regclass);


--
-- TOC entry 6265 (class 2604 OID 37938)
-- Name: financial_period_reconciliation_checklist checklist_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist ALTER COLUMN checklist_id SET DEFAULT nextval('finance.financial_period_reconciliation_checklist_checklist_id_seq'::regclass);


--
-- TOC entry 6237 (class 2604 OID 37552)
-- Name: supplier_payment_reversal_approvals reversal_approval_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals ALTER COLUMN reversal_approval_id SET DEFAULT nextval('finance.supplier_payment_reversal_approvals_reversal_approval_id_seq'::regclass);


--
-- TOC entry 6234 (class 2604 OID 37522)
-- Name: supplier_payment_reversals reversal_id; Type: DEFAULT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals ALTER COLUMN reversal_id SET DEFAULT nextval('finance.supplier_payment_reversals_reversal_id_seq'::regclass);


--
-- TOC entry 6225 (class 2604 OID 37198)
-- Name: meal_inventory_mappings mapping_id; Type: DEFAULT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings ALTER COLUMN mapping_id SET DEFAULT nextval('inventory.meal_inventory_mappings_mapping_id_seq'::regclass);


--
-- TOC entry 6229 (class 2604 OID 37233)
-- Name: production_batches production_batch_id; Type: DEFAULT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches ALTER COLUMN production_batch_id SET DEFAULT nextval('production.production_batches_production_batch_id_seq'::regclass);


--
-- TOC entry 6723 (class 2606 OID 32790)
-- Name: departments departments_department_code_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.departments
    ADD CONSTRAINT departments_department_code_key UNIQUE (department_code);


--
-- TOC entry 6725 (class 2606 OID 32788)
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (department_id);


--
-- TOC entry 6731 (class 2606 OID 32820)
-- Name: employees employees_email_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_email_key UNIQUE (email);


--
-- TOC entry 6733 (class 2606 OID 32818)
-- Name: employees employees_pkey; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_pkey PRIMARY KEY (employee_id);


--
-- TOC entry 6727 (class 2606 OID 32803)
-- Name: organizational_units organizational_units_pkey; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.organizational_units
    ADD CONSTRAINT organizational_units_pkey PRIMARY KEY (organizational_unit_id);


--
-- TOC entry 6729 (class 2606 OID 32805)
-- Name: organizational_units organizational_units_unit_code_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.organizational_units
    ADD CONSTRAINT organizational_units_unit_code_key UNIQUE (unit_code);


--
-- TOC entry 7235 (class 2606 OID 37137)
-- Name: system_roles system_roles_pkey; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.system_roles
    ADD CONSTRAINT system_roles_pkey PRIMARY KEY (role_id);


--
-- TOC entry 7237 (class 2606 OID 37139)
-- Name: system_roles system_roles_role_name_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.system_roles
    ADD CONSTRAINT system_roles_role_name_key UNIQUE (role_name);


--
-- TOC entry 7239 (class 2606 OID 37152)
-- Name: user_accounts user_accounts_employee_id_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_employee_id_key UNIQUE (employee_id);


--
-- TOC entry 7241 (class 2606 OID 37150)
-- Name: user_accounts user_accounts_pkey; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_pkey PRIMARY KEY (user_id);


--
-- TOC entry 7243 (class 2606 OID 37154)
-- Name: user_accounts user_accounts_username_key; Type: CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_username_key UNIQUE (username);


--
-- TOC entry 7332 (class 2606 OID 38060)
-- Name: approval_authorities approval_authorities_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_pkey PRIMARY KEY (authority_id);


--
-- TOC entry 6943 (class 2606 OID 34659)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_adjustment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);


--
-- TOC entry 6945 (class 2606 OID 34657)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_pkey PRIMARY KEY (adjustment_id);


--
-- TOC entry 7292 (class 2606 OID 37618)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_exception_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_exception_reference_key UNIQUE (exception_reference);


--
-- TOC entry 7294 (class 2606 OID 37616)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_pkey PRIMARY KEY (exception_id);


--
-- TOC entry 7314 (class 2606 OID 37857)
-- Name: bank_reconciliation_match_history bank_reconciliation_match_history_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_match_history
    ADD CONSTRAINT bank_reconciliation_match_history_pkey PRIMARY KEY (match_history_id);


--
-- TOC entry 7296 (class 2606 OID 37663)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_bank_transaction_id_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_bank_transaction_id_key UNIQUE (bank_transaction_id);


--
-- TOC entry 7298 (class 2606 OID 37661)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_pkey PRIMARY KEY (reconciliation_match_id);


--
-- TOC entry 6939 (class 2606 OID 34625)
-- Name: bank_reconciliations bank_reconciliations_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_pkey PRIMARY KEY (bank_reconciliation_id);


--
-- TOC entry 6941 (class 2606 OID 34627)
-- Name: bank_reconciliations bank_reconciliations_reconciliation_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);


--
-- TOC entry 7310 (class 2606 OID 37798)
-- Name: bank_statement_closure_cycles bank_statement_closure_cycles_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_pkey PRIMARY KEY (closure_cycle_id);


--
-- TOC entry 7300 (class 2606 OID 37704)
-- Name: bank_statement_closures bank_statement_closures_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_pkey PRIMARY KEY (closure_id);


--
-- TOC entry 7302 (class 2606 OID 37706)
-- Name: bank_statement_closures bank_statement_closures_statement_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_statement_reference_key UNIQUE (statement_reference);


--
-- TOC entry 6937 (class 2606 OID 34602)
-- Name: bank_statement_lines bank_statement_lines_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_pkey PRIMARY KEY (statement_line_id);


--
-- TOC entry 7304 (class 2606 OID 37727)
-- Name: bank_statement_reopenings bank_statement_reopenings_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_pkey PRIMARY KEY (reopening_id);


--
-- TOC entry 7288 (class 2606 OID 37591)
-- Name: bank_statement_transactions bank_statement_transactions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_transactions
    ADD CONSTRAINT bank_statement_transactions_pkey PRIMARY KEY (bank_transaction_id);


--
-- TOC entry 6933 (class 2606 OID 34574)
-- Name: bank_statements bank_statements_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_pkey PRIMARY KEY (bank_statement_id);


--
-- TOC entry 7306 (class 2606 OID 37763)
-- Name: bank_transaction_corrections bank_transaction_corrections_correction_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_correction_reference_key UNIQUE (correction_reference);


--
-- TOC entry 7308 (class 2606 OID 37761)
-- Name: bank_transaction_corrections bank_transaction_corrections_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_pkey PRIMARY KEY (correction_id);


--
-- TOC entry 6861 (class 2606 OID 33977)
-- Name: bank_transactions bank_transactions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_pkey PRIMARY KEY (bank_transaction_id);


--
-- TOC entry 6863 (class 2606 OID 33979)
-- Name: bank_transactions bank_transactions_transaction_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_transaction_reference_key UNIQUE (transaction_reference);


--
-- TOC entry 6875 (class 2606 OID 34063)
-- Name: cash_deposits cash_deposits_deposit_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_deposit_reference_key UNIQUE (deposit_reference);


--
-- TOC entry 6877 (class 2606 OID 34061)
-- Name: cash_deposits cash_deposits_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_pkey PRIMARY KEY (cash_deposit_id);


--
-- TOC entry 6871 (class 2606 OID 34034)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_adjustment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);


--
-- TOC entry 6873 (class 2606 OID 34032)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_pkey PRIMARY KEY (adjustment_id);


--
-- TOC entry 6865 (class 2606 OID 34003)
-- Name: cash_reconciliations cash_reconciliations_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_pkey PRIMARY KEY (reconciliation_id);


--
-- TOC entry 6867 (class 2606 OID 34007)
-- Name: cash_reconciliations cash_reconciliations_reconciliation_date_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_reconciliation_date_key UNIQUE (reconciliation_date);


--
-- TOC entry 6869 (class 2606 OID 34005)
-- Name: cash_reconciliations cash_reconciliations_reconciliation_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);


--
-- TOC entry 6915 (class 2606 OID 34422)
-- Name: chart_of_accounts chart_of_accounts_account_code_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_account_code_key UNIQUE (account_code);


--
-- TOC entry 6917 (class 2606 OID 34420)
-- Name: chart_of_accounts chart_of_accounts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_pkey PRIMARY KEY (account_id);


--
-- TOC entry 6859 (class 2606 OID 33964)
-- Name: company_bank_accounts company_bank_accounts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.company_bank_accounts
    ADD CONSTRAINT company_bank_accounts_pkey PRIMARY KEY (bank_account_id);


--
-- TOC entry 6907 (class 2606 OID 34370)
-- Name: currencies currencies_currency_code_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.currencies
    ADD CONSTRAINT currencies_currency_code_key UNIQUE (currency_code);


--
-- TOC entry 6909 (class 2606 OID 34368)
-- Name: currencies currencies_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.currencies
    ADD CONSTRAINT currencies_pkey PRIMARY KEY (currency_id);


--
-- TOC entry 6855 (class 2606 OID 33937)
-- Name: customer_account_statements customer_account_statements_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_pkey PRIMARY KEY (statement_id);


--
-- TOC entry 6857 (class 2606 OID 33939)
-- Name: customer_account_statements customer_account_statements_statement_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_statement_reference_key UNIQUE (statement_reference);


--
-- TOC entry 6835 (class 2606 OID 33769)
-- Name: customer_invoices customer_invoices_invoice_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_invoice_reference_key UNIQUE (invoice_reference);


--
-- TOC entry 6837 (class 2606 OID 33767)
-- Name: customer_invoices customer_invoices_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_pkey PRIMARY KEY (invoice_id);


--
-- TOC entry 6849 (class 2606 OID 33909)
-- Name: customer_payment_receipts customer_payment_receipts_payment_id_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_payment_id_key UNIQUE (payment_id);


--
-- TOC entry 6851 (class 2606 OID 33905)
-- Name: customer_payment_receipts customer_payment_receipts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_pkey PRIMARY KEY (receipt_id);


--
-- TOC entry 6853 (class 2606 OID 33907)
-- Name: customer_payment_receipts customer_payment_receipts_receipt_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_receipt_reference_key UNIQUE (receipt_reference);


--
-- TOC entry 7346 (class 2606 OID 38202)
-- Name: customer_payment_status_history customer_payment_status_history_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_pkey PRIMARY KEY (history_id);


--
-- TOC entry 6839 (class 2606 OID 33807)
-- Name: customer_payments customer_payments_payment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_payment_reference_key UNIQUE (payment_reference);


--
-- TOC entry 6841 (class 2606 OID 33805)
-- Name: customer_payments customer_payments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_pkey PRIMARY KEY (payment_id);


--
-- TOC entry 6845 (class 2606 OID 33861)
-- Name: customer_refunds customer_refunds_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_pkey PRIMARY KEY (refund_id);


--
-- TOC entry 6847 (class 2606 OID 33863)
-- Name: customer_refunds customer_refunds_refund_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_refund_reference_key UNIQUE (refund_reference);


--
-- TOC entry 6911 (class 2606 OID 34382)
-- Name: exchange_rates exchange_rates_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_pkey PRIMARY KEY (exchange_rate_id);


--
-- TOC entry 6887 (class 2606 OID 34174)
-- Name: expense_documents expense_documents_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_pkey PRIMARY KEY (expense_document_id);


--
-- TOC entry 6883 (class 2606 OID 34137)
-- Name: expense_payments expense_payments_payment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_payment_reference_key UNIQUE (payment_reference);


--
-- TOC entry 6885 (class 2606 OID 34135)
-- Name: expense_payments expense_payments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_pkey PRIMARY KEY (expense_payment_id);


--
-- TOC entry 6879 (class 2606 OID 34108)
-- Name: expense_requests expense_requests_expense_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_expense_reference_key UNIQUE (expense_reference);


--
-- TOC entry 6881 (class 2606 OID 34106)
-- Name: expense_requests expense_requests_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_pkey PRIMARY KEY (expense_request_id);


--
-- TOC entry 7328 (class 2606 OID 38014)
-- Name: financial_period_approvals financial_period_approvals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_pkey PRIMARY KEY (period_approval_id);


--
-- TOC entry 7316 (class 2606 OID 37918)
-- Name: financial_period_closures financial_period_closures_closure_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_closure_reference_key UNIQUE (closure_reference);


--
-- TOC entry 7318 (class 2606 OID 37916)
-- Name: financial_period_closures financial_period_closures_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_pkey PRIMARY KEY (period_closure_id);


--
-- TOC entry 7324 (class 2606 OID 37976)
-- Name: financial_period_control_templates financial_period_control_templates_control_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_control_templates
    ADD CONSTRAINT financial_period_control_templates_control_reference_key UNIQUE (control_reference);


--
-- TOC entry 7326 (class 2606 OID 37974)
-- Name: financial_period_control_templates financial_period_control_templates_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_control_templates
    ADD CONSTRAINT financial_period_control_templates_pkey PRIMARY KEY (template_id);


--
-- TOC entry 7343 (class 2606 OID 38140)
-- Name: financial_period_follow_up_history financial_period_follow_up_history_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_pkey PRIMARY KEY (history_id);


--
-- TOC entry 7336 (class 2606 OID 38098)
-- Name: financial_period_follow_ups financial_period_follow_ups_follow_up_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_follow_up_reference_key UNIQUE (follow_up_reference);


--
-- TOC entry 7338 (class 2606 OID 38096)
-- Name: financial_period_follow_ups financial_period_follow_ups_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_pkey PRIMARY KEY (follow_up_id);


--
-- TOC entry 7320 (class 2606 OID 37944)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklist_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_pkey PRIMARY KEY (checklist_id);


--
-- TOC entry 6919 (class 2606 OID 34441)
-- Name: financial_periods financial_periods_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_pkey PRIMARY KEY (financial_period_id);


--
-- TOC entry 6987 (class 2606 OID 35031)
-- Name: goods_received_note_items goods_received_note_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_pkey PRIMARY KEY (grn_item_id);


--
-- TOC entry 6983 (class 2606 OID 35000)
-- Name: goods_received_notes goods_received_notes_grn_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_grn_reference_key UNIQUE (grn_reference);


--
-- TOC entry 6985 (class 2606 OID 34998)
-- Name: goods_received_notes goods_received_notes_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_pkey PRIMARY KEY (grn_id);


--
-- TOC entry 6921 (class 2606 OID 34471)
-- Name: journal_entries journal_entries_journal_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_journal_reference_key UNIQUE (journal_reference);


--
-- TOC entry 6923 (class 2606 OID 34469)
-- Name: journal_entries journal_entries_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_pkey PRIMARY KEY (journal_entry_id);


--
-- TOC entry 6925 (class 2606 OID 34510)
-- Name: journal_entry_lines journal_entry_lines_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_pkey PRIMARY KEY (journal_line_id);


--
-- TOC entry 6929 (class 2606 OID 34540)
-- Name: journal_reversals journal_reversals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_pkey PRIMARY KEY (reversal_id);


--
-- TOC entry 6931 (class 2606 OID 34542)
-- Name: journal_reversals journal_reversals_reversal_journal_entry_id_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_reversal_journal_entry_id_key UNIQUE (reversal_journal_entry_id);


--
-- TOC entry 6843 (class 2606 OID 33838)
-- Name: payment_evidence payment_evidence_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_pkey PRIMARY KEY (evidence_id);


--
-- TOC entry 6901 (class 2606 OID 34303)
-- Name: petty_cash_claim_documents petty_cash_claim_documents_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_pkey PRIMARY KEY (document_id);


--
-- TOC entry 6897 (class 2606 OID 34271)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_claim_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_claim_reference_key UNIQUE (claim_reference);


--
-- TOC entry 6899 (class 2606 OID 34269)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_pkey PRIMARY KEY (claim_id);


--
-- TOC entry 6889 (class 2606 OID 34208)
-- Name: petty_cash_funds petty_cash_funds_fund_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_fund_reference_key UNIQUE (fund_reference);


--
-- TOC entry 6891 (class 2606 OID 34206)
-- Name: petty_cash_funds petty_cash_funds_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_pkey PRIMARY KEY (petty_cash_fund_id);


--
-- TOC entry 6903 (class 2606 OID 34325)
-- Name: petty_cash_replenishments petty_cash_replenishments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_pkey PRIMARY KEY (replenishment_id);


--
-- TOC entry 6905 (class 2606 OID 34327)
-- Name: petty_cash_replenishments petty_cash_replenishments_replenishment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_replenishment_reference_key UNIQUE (replenishment_reference);


--
-- TOC entry 6893 (class 2606 OID 34228)
-- Name: petty_cash_transactions petty_cash_transactions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_pkey PRIMARY KEY (petty_cash_transaction_id);


--
-- TOC entry 6895 (class 2606 OID 34230)
-- Name: petty_cash_transactions petty_cash_transactions_transaction_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_transaction_reference_key UNIQUE (transaction_reference);


--
-- TOC entry 6981 (class 2606 OID 34974)
-- Name: purchase_order_approvals purchase_order_approvals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_pkey PRIMARY KEY (approval_id);


--
-- TOC entry 6979 (class 2606 OID 34954)
-- Name: purchase_order_items purchase_order_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_pkey PRIMARY KEY (purchase_order_item_id);


--
-- TOC entry 6975 (class 2606 OID 34906)
-- Name: purchase_orders purchase_orders_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_pkey PRIMARY KEY (purchase_order_id);


--
-- TOC entry 6977 (class 2606 OID 34908)
-- Name: purchase_orders purchase_orders_purchase_order_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_purchase_order_reference_key UNIQUE (purchase_order_reference);


--
-- TOC entry 6959 (class 2606 OID 34787)
-- Name: purchase_request_items purchase_request_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_request_items
    ADD CONSTRAINT purchase_request_items_pkey PRIMARY KEY (purchase_request_item_id);


--
-- TOC entry 6955 (class 2606 OID 34755)
-- Name: purchase_requests purchase_requests_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_pkey PRIMARY KEY (purchase_request_id);


--
-- TOC entry 6957 (class 2606 OID 34757)
-- Name: purchase_requests purchase_requests_request_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_request_reference_key UNIQUE (request_reference);


--
-- TOC entry 7021 (class 2606 OID 35368)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_pkey PRIMARY KEY (reconciliation_id);


--
-- TOC entry 7023 (class 2606 OID 35370)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_reconciliation_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);


--
-- TOC entry 7017 (class 2606 OID 35323)
-- Name: supplier_account_transactions supplier_account_transactions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_pkey PRIMARY KEY (transaction_id);


--
-- TOC entry 7019 (class 2606 OID 35325)
-- Name: supplier_account_transactions supplier_account_transactions_transaction_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_transaction_reference_key UNIQUE (transaction_reference);


--
-- TOC entry 7063 (class 2606 OID 35733)
-- Name: supplier_branch_contacts supplier_branch_contacts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branch_contacts
    ADD CONSTRAINT supplier_branch_contacts_pkey PRIMARY KEY (branch_contact_id);


--
-- TOC entry 7059 (class 2606 OID 35713)
-- Name: supplier_branches supplier_branches_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT supplier_branches_pkey PRIMARY KEY (supplier_branch_id);


--
-- TOC entry 7047 (class 2606 OID 35611)
-- Name: supplier_communications supplier_communications_communication_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_communication_reference_key UNIQUE (communication_reference);


--
-- TOC entry 7049 (class 2606 OID 35609)
-- Name: supplier_communications supplier_communications_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_pkey PRIMARY KEY (communication_id);


--
-- TOC entry 6951 (class 2606 OID 34713)
-- Name: supplier_contacts supplier_contacts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contacts
    ADD CONSTRAINT supplier_contacts_pkey PRIMARY KEY (supplier_contact_id);


--
-- TOC entry 7039 (class 2606 OID 35528)
-- Name: supplier_contract_items supplier_contract_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_items
    ADD CONSTRAINT supplier_contract_items_pkey PRIMARY KEY (contract_item_id);


--
-- TOC entry 7041 (class 2606 OID 35546)
-- Name: supplier_contract_renewals supplier_contract_renewals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_pkey PRIMARY KEY (renewal_id);


--
-- TOC entry 7043 (class 2606 OID 35548)
-- Name: supplier_contract_renewals supplier_contract_renewals_renewal_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_renewal_reference_key UNIQUE (renewal_reference);


--
-- TOC entry 7035 (class 2606 OID 35493)
-- Name: supplier_contracts supplier_contracts_contract_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_contract_reference_key UNIQUE (contract_reference);


--
-- TOC entry 7037 (class 2606 OID 35491)
-- Name: supplier_contracts supplier_contracts_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_pkey PRIMARY KEY (contract_id);


--
-- TOC entry 7031 (class 2606 OID 35452)
-- Name: supplier_corrective_actions supplier_corrective_actions_issue_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_issue_reference_key UNIQUE (issue_reference);


--
-- TOC entry 7033 (class 2606 OID 35450)
-- Name: supplier_corrective_actions supplier_corrective_actions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_pkey PRIMARY KEY (corrective_action_id);


--
-- TOC entry 7015 (class 2606 OID 35299)
-- Name: supplier_credit_note_items supplier_credit_note_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_pkey PRIMARY KEY (credit_note_item_id);


--
-- TOC entry 7009 (class 2606 OID 35255)
-- Name: supplier_credit_notes supplier_credit_notes_credit_note_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_credit_note_reference_key UNIQUE (credit_note_reference);


--
-- TOC entry 7011 (class 2606 OID 35253)
-- Name: supplier_credit_notes supplier_credit_notes_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_pkey PRIMARY KEY (credit_note_id);


--
-- TOC entry 6989 (class 2606 OID 35053)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_pkey PRIMARY KEY (inspection_id);


--
-- TOC entry 7065 (class 2606 OID 35751)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_pkey PRIMARY KEY (delivery_schedule_id);


--
-- TOC entry 6991 (class 2606 OID 35083)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_pkey PRIMARY KEY (shortage_id);


--
-- TOC entry 7045 (class 2606 OID 35577)
-- Name: supplier_documents supplier_documents_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_pkey PRIMARY KEY (supplier_document_id);


--
-- TOC entry 6953 (class 2606 OID 34730)
-- Name: supplier_evaluations supplier_evaluations_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_pkey PRIMARY KEY (evaluation_id);


--
-- TOC entry 6999 (class 2606 OID 35147)
-- Name: supplier_invoice_items supplier_invoice_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_pkey PRIMARY KEY (supplier_invoice_item_id);


--
-- TOC entry 6993 (class 2606 OID 35113)
-- Name: supplier_invoices supplier_invoices_invoice_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_invoice_reference_key UNIQUE (invoice_reference);


--
-- TOC entry 6995 (class 2606 OID 35111)
-- Name: supplier_invoices supplier_invoices_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_pkey PRIMARY KEY (supplier_invoice_id);


--
-- TOC entry 7005 (class 2606 OID 35208)
-- Name: supplier_payment_approvals supplier_payment_approvals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_pkey PRIMARY KEY (approval_id);


--
-- TOC entry 7007 (class 2606 OID 35229)
-- Name: supplier_payment_evidence supplier_payment_evidence_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_pkey PRIMARY KEY (evidence_id);


--
-- TOC entry 7284 (class 2606 OID 37559)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_pkey PRIMARY KEY (reversal_approval_id);


--
-- TOC entry 7286 (class 2606 OID 37561)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_reversal_id_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_reversal_id_key UNIQUE (reversal_id);


--
-- TOC entry 7278 (class 2606 OID 37529)
-- Name: supplier_payment_reversals supplier_payment_reversals_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_pkey PRIMARY KEY (reversal_id);


--
-- TOC entry 7280 (class 2606 OID 37531)
-- Name: supplier_payment_reversals supplier_payment_reversals_reversal_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_reversal_reference_key UNIQUE (reversal_reference);


--
-- TOC entry 7282 (class 2606 OID 37533)
-- Name: supplier_payment_reversals supplier_payment_reversals_supplier_payment_id_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_supplier_payment_id_key UNIQUE (supplier_payment_id);


--
-- TOC entry 7001 (class 2606 OID 35173)
-- Name: supplier_payments supplier_payments_payment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_payment_reference_key UNIQUE (payment_reference);


--
-- TOC entry 7003 (class 2606 OID 35171)
-- Name: supplier_payments supplier_payments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_pkey PRIMARY KEY (supplier_payment_id);


--
-- TOC entry 7027 (class 2606 OID 35422)
-- Name: supplier_performance_reviews supplier_performance_reviews_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_pkey PRIMARY KEY (performance_review_id);


--
-- TOC entry 6965 (class 2606 OID 34840)
-- Name: supplier_quotation_items supplier_quotation_items_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_pkey PRIMARY KEY (quotation_item_id);


--
-- TOC entry 6961 (class 2606 OID 34805)
-- Name: supplier_quotations supplier_quotations_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_pkey PRIMARY KEY (quotation_id);


--
-- TOC entry 6963 (class 2606 OID 34807)
-- Name: supplier_quotations supplier_quotations_quotation_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_quotation_reference_key UNIQUE (quotation_reference);


--
-- TOC entry 7025 (class 2606 OID 35399)
-- Name: supplier_reconciliation_discrepancies supplier_reconciliation_discrepancies_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_pkey PRIMARY KEY (discrepancy_id);


--
-- TOC entry 7055 (class 2606 OID 35676)
-- Name: supplier_restrictions supplier_restrictions_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_pkey PRIMARY KEY (restriction_id);


--
-- TOC entry 7057 (class 2606 OID 35678)
-- Name: supplier_restrictions supplier_restrictions_restriction_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_restriction_reference_key UNIQUE (restriction_reference);


--
-- TOC entry 7051 (class 2606 OID 35651)
-- Name: supplier_risk_assessments supplier_risk_assessments_assessment_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_assessment_reference_key UNIQUE (assessment_reference);


--
-- TOC entry 7053 (class 2606 OID 35649)
-- Name: supplier_risk_assessments supplier_risk_assessments_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_pkey PRIMARY KEY (risk_assessment_id);


--
-- TOC entry 6969 (class 2606 OID 34864)
-- Name: supplier_selections supplier_selections_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_pkey PRIMARY KEY (selection_id);


--
-- TOC entry 6971 (class 2606 OID 34866)
-- Name: supplier_selections supplier_selections_selection_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_selection_reference_key UNIQUE (selection_reference);


--
-- TOC entry 6947 (class 2606 OID 34690)
-- Name: suppliers suppliers_pkey; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_pkey PRIMARY KEY (supplier_id);


--
-- TOC entry 6949 (class 2606 OID 34692)
-- Name: suppliers suppliers_supplier_reference_key; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_supplier_reference_key UNIQUE (supplier_reference);


--
-- TOC entry 6935 (class 2606 OID 34576)
-- Name: bank_statements uq_bank_statement_reference; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT uq_bank_statement_reference UNIQUE (bank_account_id, statement_reference);


--
-- TOC entry 7290 (class 2606 OID 37593)
-- Name: bank_statement_transactions uq_bank_statement_transaction; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_transactions
    ADD CONSTRAINT uq_bank_statement_transaction UNIQUE (bank_account_reference, statement_reference, transaction_reference);


--
-- TOC entry 6913 (class 2606 OID 34384)
-- Name: exchange_rates uq_exchange_rate_effective_date; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT uq_exchange_rate_effective_date UNIQUE (from_currency_id, to_currency_id, effective_date);


--
-- TOC entry 7330 (class 2606 OID 38031)
-- Name: financial_period_approvals uq_financial_period_approval_stage; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT uq_financial_period_approval_stage UNIQUE (period_closure_id, approval_stage);


--
-- TOC entry 6927 (class 2606 OID 34512)
-- Name: journal_entry_lines uq_journal_line_number; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT uq_journal_line_number UNIQUE (journal_entry_id, line_number);


--
-- TOC entry 7322 (class 2606 OID 37946)
-- Name: financial_period_reconciliation_checklist uq_period_control; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT uq_period_control UNIQUE (period_closure_id, control_reference);


--
-- TOC entry 6973 (class 2606 OID 37425)
-- Name: supplier_selections uq_purchase_request_quotation_selection; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT uq_purchase_request_quotation_selection UNIQUE (purchase_request_id, quotation_id);


--
-- TOC entry 6967 (class 2606 OID 34842)
-- Name: supplier_quotation_items uq_quotation_request_item; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT uq_quotation_request_item UNIQUE (quotation_id, purchase_request_item_id);


--
-- TOC entry 7312 (class 2606 OID 37800)
-- Name: bank_statement_closure_cycles uq_statement_closure_cycle; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT uq_statement_closure_cycle UNIQUE (closure_id, cycle_number);


--
-- TOC entry 7061 (class 2606 OID 35715)
-- Name: supplier_branches uq_supplier_branch_code; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT uq_supplier_branch_code UNIQUE (supplier_id, branch_code);


--
-- TOC entry 7013 (class 2606 OID 35257)
-- Name: supplier_credit_notes uq_supplier_credit_note_number; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT uq_supplier_credit_note_number UNIQUE (supplier_id, credit_note_number);


--
-- TOC entry 6997 (class 2606 OID 35115)
-- Name: supplier_invoices uq_supplier_invoice_number; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT uq_supplier_invoice_number UNIQUE (supplier_id, supplier_invoice_number);


--
-- TOC entry 7029 (class 2606 OID 35424)
-- Name: supplier_performance_reviews uq_supplier_review_period; Type: CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT uq_supplier_review_period UNIQUE (supplier_id, review_period_start, review_period_end);


--
-- TOC entry 6735 (class 2606 OID 32853)
-- Name: employee_attendance employee_attendance_pkey; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_pkey PRIMARY KEY (attendance_id);


--
-- TOC entry 6739 (class 2606 OID 32879)
-- Name: employee_leave_requests employee_leave_requests_pkey; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_pkey PRIMARY KEY (leave_request_id);


--
-- TOC entry 6741 (class 2606 OID 32903)
-- Name: employee_payroll employee_payroll_pkey; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_pkey PRIMARY KEY (payroll_id);


--
-- TOC entry 6745 (class 2606 OID 32933)
-- Name: salary_payments salary_payments_payment_reference_key; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_payment_reference_key UNIQUE (payment_reference);


--
-- TOC entry 6747 (class 2606 OID 32931)
-- Name: salary_payments salary_payments_pkey; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_pkey PRIMARY KEY (salary_payment_id);


--
-- TOC entry 6737 (class 2606 OID 32855)
-- Name: employee_attendance uq_employee_attendance_date; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT uq_employee_attendance_date UNIQUE (employee_id, attendance_date);


--
-- TOC entry 6743 (class 2606 OID 32905)
-- Name: employee_payroll uq_employee_payroll_month; Type: CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT uq_employee_payroll_month UNIQUE (employee_id, payroll_month);


--
-- TOC entry 7120 (class 2606 OID 36094)
-- Name: batch_storage batch_storage_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_pkey PRIMARY KEY (batch_storage_id);


--
-- TOC entry 7203 (class 2606 OID 36852)
-- Name: cycle_count_schedules cycle_count_schedules_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_pkey PRIMARY KEY (schedule_id);


--
-- TOC entry 7205 (class 2606 OID 36854)
-- Name: cycle_count_schedules cycle_count_schedules_schedule_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_schedule_reference_key UNIQUE (schedule_reference);


--
-- TOC entry 7160 (class 2606 OID 36469)
-- Name: expired_stock expired_stock_expiry_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_expiry_reference_key UNIQUE (expiry_reference);


--
-- TOC entry 7162 (class 2606 OID 36467)
-- Name: expired_stock expired_stock_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_pkey PRIMARY KEY (expired_stock_id);


--
-- TOC entry 7189 (class 2606 OID 36749)
-- Name: expiry_monitoring expiry_monitoring_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_pkey PRIMARY KEY (expiry_monitoring_id);


--
-- TOC entry 7106 (class 2606 OID 36017)
-- Name: goods_receipt_items goods_receipt_items_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_pkey PRIMARY KEY (goods_receipt_item_id);


--
-- TOC entry 7102 (class 2606 OID 35988)
-- Name: goods_receipts goods_receipts_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_pkey PRIMARY KEY (goods_receipt_id);


--
-- TOC entry 7104 (class 2606 OID 35990)
-- Name: goods_receipts goods_receipts_receipt_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_receipt_reference_key UNIQUE (receipt_reference);


--
-- TOC entry 7174 (class 2606 OID 36622)
-- Name: inventory_approvals inventory_approvals_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_pkey PRIMARY KEY (inventory_approval_id);


--
-- TOC entry 7177 (class 2606 OID 36642)
-- Name: inventory_audit_logs inventory_audit_logs_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_audit_logs
    ADD CONSTRAINT inventory_audit_logs_pkey PRIMARY KEY (audit_log_id);


--
-- TOC entry 7170 (class 2606 OID 36602)
-- Name: inventory_documents inventory_documents_document_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_document_reference_key UNIQUE (document_reference);


--
-- TOC entry 7172 (class 2606 OID 36600)
-- Name: inventory_documents inventory_documents_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_pkey PRIMARY KEY (inventory_document_id);


--
-- TOC entry 7185 (class 2606 OID 36709)
-- Name: inventory_valuations inventory_valuations_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_pkey PRIMARY KEY (valuation_id);


--
-- TOC entry 7187 (class 2606 OID 36711)
-- Name: inventory_valuations inventory_valuations_valuation_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_valuation_reference_key UNIQUE (valuation_reference);


--
-- TOC entry 7067 (class 2606 OID 35786)
-- Name: item_categories item_categories_category_code_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_categories
    ADD CONSTRAINT item_categories_category_code_key UNIQUE (category_code);


--
-- TOC entry 7069 (class 2606 OID 35784)
-- Name: item_categories item_categories_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_categories
    ADD CONSTRAINT item_categories_pkey PRIMARY KEY (category_id);


--
-- TOC entry 7183 (class 2606 OID 36682)
-- Name: item_costs item_costs_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_pkey PRIMARY KEY (item_cost_id);


--
-- TOC entry 7179 (class 2606 OID 36660)
-- Name: item_reorder_settings item_reorder_settings_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_pkey PRIMARY KEY (reorder_setting_id);


--
-- TOC entry 7083 (class 2606 OID 35863)
-- Name: item_unit_conversions item_unit_conversions_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_pkey PRIMARY KEY (item_unit_conversion_id);


--
-- TOC entry 7079 (class 2606 OID 35841)
-- Name: items items_item_code_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_item_code_key UNIQUE (item_code);


--
-- TOC entry 7081 (class 2606 OID 35839)
-- Name: items items_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_pkey PRIMARY KEY (item_id);


--
-- TOC entry 7245 (class 2606 OID 37203)
-- Name: meal_inventory_mappings meal_inventory_mappings_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT meal_inventory_mappings_pkey PRIMARY KEY (mapping_id);


--
-- TOC entry 7272 (class 2606 OID 37346)
-- Name: quality_releases quality_releases_inventory_approval_id_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_inventory_approval_id_key UNIQUE (inventory_approval_id);


--
-- TOC entry 7274 (class 2606 OID 37344)
-- Name: quality_releases quality_releases_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_pkey PRIMARY KEY (quality_release_id);


--
-- TOC entry 7276 (class 2606 OID 37402)
-- Name: quality_releases quality_releases_stock_movement_id_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_stock_movement_id_key UNIQUE (stock_movement_id);


--
-- TOC entry 7207 (class 2606 OID 36882)
-- Name: reorder_history reorder_history_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_pkey PRIMARY KEY (reorder_history_id);


--
-- TOC entry 7136 (class 2606 OID 36250)
-- Name: stock_adjustments stock_adjustments_adjustment_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_adjustment_reference_key UNIQUE (adjustment_reference);


--
-- TOC entry 7138 (class 2606 OID 36248)
-- Name: stock_adjustments stock_adjustments_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_pkey PRIMARY KEY (adjustment_id);


--
-- TOC entry 7148 (class 2606 OID 36354)
-- Name: stock_alerts stock_alerts_alert_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_alert_reference_key UNIQUE (alert_reference);


--
-- TOC entry 7150 (class 2606 OID 36352)
-- Name: stock_alerts stock_alerts_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_pkey PRIMARY KEY (stock_alert_id);


--
-- TOC entry 7095 (class 2606 OID 35928)
-- Name: stock_balances stock_balances_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_pkey PRIMARY KEY (stock_balance_id);


--
-- TOC entry 7112 (class 2606 OID 36074)
-- Name: stock_batches stock_batches_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_pkey PRIMARY KEY (batch_id);


--
-- TOC entry 7128 (class 2606 OID 36160)
-- Name: stock_issues stock_issues_issue_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_issue_reference_key UNIQUE (issue_reference);


--
-- TOC entry 7130 (class 2606 OID 36158)
-- Name: stock_issues stock_issues_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_pkey PRIMARY KEY (stock_issue_id);


--
-- TOC entry 7209 (class 2606 OID 36919)
-- Name: stock_movement_approvals stock_movement_approvals_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_pkey PRIMARY KEY (movement_approval_id);


--
-- TOC entry 7100 (class 2606 OID 35954)
-- Name: stock_movements stock_movements_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_pkey PRIMARY KEY (stock_movement_id);


--
-- TOC entry 7110 (class 2606 OID 36052)
-- Name: stock_receipt_inspections stock_receipt_inspections_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_pkey PRIMARY KEY (inspection_id);


--
-- TOC entry 7199 (class 2606 OID 36817)
-- Name: stock_reconciliation_items stock_reconciliation_items_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_pkey PRIMARY KEY (reconciliation_item_id);


--
-- TOC entry 7193 (class 2606 OID 36780)
-- Name: stock_reconciliations stock_reconciliations_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_pkey PRIMARY KEY (reconciliation_id);


--
-- TOC entry 7195 (class 2606 OID 36782)
-- Name: stock_reconciliations stock_reconciliations_reconciliation_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_reconciliation_reference_key UNIQUE (reconciliation_reference);


--
-- TOC entry 7152 (class 2606 OID 36382)
-- Name: stock_replenishment_requests stock_replenishment_requests_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_pkey PRIMARY KEY (replenishment_request_id);


--
-- TOC entry 7154 (class 2606 OID 36384)
-- Name: stock_replenishment_requests stock_replenishment_requests_replenishment_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_replenishment_reference_key UNIQUE (replenishment_reference);


--
-- TOC entry 7124 (class 2606 OID 36118)
-- Name: stock_reservations stock_reservations_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_pkey PRIMARY KEY (reservation_id);


--
-- TOC entry 7126 (class 2606 OID 36120)
-- Name: stock_reservations stock_reservations_reservation_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_reservation_reference_key UNIQUE (reservation_reference);


--
-- TOC entry 7132 (class 2606 OID 36205)
-- Name: stock_returns stock_returns_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_pkey PRIMARY KEY (stock_return_id);


--
-- TOC entry 7134 (class 2606 OID 36207)
-- Name: stock_returns stock_returns_return_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_return_reference_key UNIQUE (return_reference);


--
-- TOC entry 7211 (class 2606 OID 36944)
-- Name: stock_transfer_history stock_transfer_history_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_pkey PRIMARY KEY (transfer_history_id);


--
-- TOC entry 7164 (class 2606 OID 36513)
-- Name: stock_transfers stock_transfers_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_pkey PRIMARY KEY (stock_transfer_id);


--
-- TOC entry 7166 (class 2606 OID 36515)
-- Name: stock_transfers stock_transfers_transfer_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_transfer_reference_key UNIQUE (transfer_reference);


--
-- TOC entry 7156 (class 2606 OID 36418)
-- Name: stock_wastage stock_wastage_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_pkey PRIMARY KEY (wastage_id);


--
-- TOC entry 7158 (class 2606 OID 36420)
-- Name: stock_wastage stock_wastage_wastage_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_wastage_reference_key UNIQUE (wastage_reference);


--
-- TOC entry 7144 (class 2606 OID 36317)
-- Name: stocktake_items stocktake_items_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_pkey PRIMARY KEY (stocktake_item_id);


--
-- TOC entry 7140 (class 2606 OID 36288)
-- Name: stocktakes stocktakes_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_pkey PRIMARY KEY (stocktake_id);


--
-- TOC entry 7142 (class 2606 OID 36290)
-- Name: stocktakes stocktakes_stocktake_reference_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_stocktake_reference_key UNIQUE (stocktake_reference);


--
-- TOC entry 7091 (class 2606 OID 35910)
-- Name: storage_locations storage_locations_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT storage_locations_pkey PRIMARY KEY (storage_location_id);


--
-- TOC entry 7168 (class 2606 OID 36569)
-- Name: temperature_logs temperature_logs_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_pkey PRIMARY KEY (temperature_log_id);


--
-- TOC entry 7075 (class 2606 OID 35811)
-- Name: unit_conversions unit_conversions_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_pkey PRIMARY KEY (conversion_id);


--
-- TOC entry 7071 (class 2606 OID 35798)
-- Name: units_of_measure units_of_measure_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.units_of_measure
    ADD CONSTRAINT units_of_measure_pkey PRIMARY KEY (unit_id);


--
-- TOC entry 7073 (class 2606 OID 35800)
-- Name: units_of_measure units_of_measure_unit_code_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.units_of_measure
    ADD CONSTRAINT units_of_measure_unit_code_key UNIQUE (unit_code);


--
-- TOC entry 7191 (class 2606 OID 36751)
-- Name: expiry_monitoring uq_batch_expiry_stage; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT uq_batch_expiry_stage UNIQUE (batch_id, alert_stage);


--
-- TOC entry 7122 (class 2606 OID 36096)
-- Name: batch_storage uq_batch_storage_location; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT uq_batch_storage_location UNIQUE (batch_id, storage_location_id);


--
-- TOC entry 7108 (class 2606 OID 36019)
-- Name: goods_receipt_items uq_goods_receipt_purchase_item; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT uq_goods_receipt_purchase_item UNIQUE (goods_receipt_id, purchase_order_item_id);


--
-- TOC entry 7248 (class 2606 OID 37207)
-- Name: meal_inventory_mappings uq_inventory_item_mapping; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_inventory_item_mapping UNIQUE (item_id);


--
-- TOC entry 7114 (class 2606 OID 36076)
-- Name: stock_batches uq_item_batch_number; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_item_batch_number UNIQUE (item_id, batch_number);


--
-- TOC entry 7181 (class 2606 OID 36662)
-- Name: item_reorder_settings uq_item_reorder_setting; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT uq_item_reorder_setting UNIQUE (item_id);


--
-- TOC entry 7097 (class 2606 OID 35930)
-- Name: stock_balances uq_item_storage_balance; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT uq_item_storage_balance UNIQUE (item_id, storage_location_id);


--
-- TOC entry 7085 (class 2606 OID 35865)
-- Name: item_unit_conversions uq_item_unit_conversion; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT uq_item_unit_conversion UNIQUE (item_id, from_unit_id, to_unit_id);


--
-- TOC entry 7250 (class 2606 OID 37221)
-- Name: meal_inventory_mappings uq_mapping_meal_pair; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_mapping_meal_pair UNIQUE (mapping_id, meal_id);


--
-- TOC entry 7252 (class 2606 OID 37205)
-- Name: meal_inventory_mappings uq_meal_inventory_mapping; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT uq_meal_inventory_mapping UNIQUE (meal_id, item_id);


--
-- TOC entry 7201 (class 2606 OID 36819)
-- Name: stock_reconciliation_items uq_reconciliation_stocktake_item; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT uq_reconciliation_stocktake_item UNIQUE (reconciliation_id, stocktake_item_id);


--
-- TOC entry 7116 (class 2606 OID 37289)
-- Name: stock_batches uq_stock_batch_item_pair; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_stock_batch_item_pair UNIQUE (batch_id, item_id);


--
-- TOC entry 7118 (class 2606 OID 37327)
-- Name: stock_batches uq_stock_batches_production_batch; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT uq_stock_batches_production_batch UNIQUE (production_batch_id);


--
-- TOC entry 7146 (class 2606 OID 36319)
-- Name: stocktake_items uq_stocktake_item_location; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT uq_stocktake_item_location UNIQUE (stocktake_id, item_id, storage_location_id);


--
-- TOC entry 7197 (class 2606 OID 36784)
-- Name: stock_reconciliations uq_stocktake_reconciliation; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT uq_stocktake_reconciliation UNIQUE (stocktake_id);


--
-- TOC entry 7077 (class 2606 OID 35813)
-- Name: unit_conversions uq_unit_conversion; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT uq_unit_conversion UNIQUE (from_unit_id, to_unit_id);


--
-- TOC entry 7093 (class 2606 OID 35912)
-- Name: storage_locations uq_warehouse_location; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT uq_warehouse_location UNIQUE (warehouse_id, location_code);


--
-- TOC entry 7087 (class 2606 OID 35893)
-- Name: warehouses warehouses_pkey; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.warehouses
    ADD CONSTRAINT warehouses_pkey PRIMARY KEY (warehouse_id);


--
-- TOC entry 7089 (class 2606 OID 35895)
-- Name: warehouses warehouses_warehouse_code_key; Type: CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.warehouses
    ADD CONSTRAINT warehouses_warehouse_code_key UNIQUE (warehouse_code);


--
-- TOC entry 7229 (class 2606 OID 37100)
-- Name: equipment equipment_equipment_code_key; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_equipment_code_key UNIQUE (equipment_code);


--
-- TOC entry 7233 (class 2606 OID 37117)
-- Name: equipment_maintenance equipment_maintenance_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_pkey PRIMARY KEY (maintenance_id);


--
-- TOC entry 7231 (class 2606 OID 37098)
-- Name: equipment equipment_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_pkey PRIMARY KEY (equipment_id);


--
-- TOC entry 7224 (class 2606 OID 37038)
-- Name: ingredient_usage ingredient_usage_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_pkey PRIMARY KEY (usage_id);


--
-- TOC entry 7259 (class 2606 OID 37243)
-- Name: production_batches production_batches_batch_number_key; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT production_batches_batch_number_key UNIQUE (batch_number);


--
-- TOC entry 7261 (class 2606 OID 37241)
-- Name: production_batches production_batches_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT production_batches_pkey PRIMARY KEY (production_batch_id);


--
-- TOC entry 7221 (class 2606 OID 37018)
-- Name: production_orders production_orders_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_pkey PRIMARY KEY (production_order_id);


--
-- TOC entry 7227 (class 2606 OID 37079)
-- Name: quality_inspections quality_inspections_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_pkey PRIMARY KEY (inspection_id);


--
-- TOC entry 7217 (class 2606 OID 36990)
-- Name: recipe_ingredients recipe_ingredients_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_pkey PRIMARY KEY (recipe_ingredient_id);


--
-- TOC entry 7219 (class 2606 OID 36992)
-- Name: recipe_ingredients recipe_ingredients_recipe_id_item_id_key; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_recipe_id_item_id_key UNIQUE (recipe_id, item_id);


--
-- TOC entry 7213 (class 2606 OID 36978)
-- Name: recipes recipes_meal_id_recipe_version_key; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_meal_id_recipe_version_key UNIQUE (meal_id, recipe_version);


--
-- TOC entry 7215 (class 2606 OID 36976)
-- Name: recipes recipes_pkey; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_pkey PRIMARY KEY (recipe_id);


--
-- TOC entry 7263 (class 2606 OID 37281)
-- Name: production_batches uq_production_batch_order_pair; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT uq_production_batch_order_pair UNIQUE (production_batch_id, production_order_id);


--
-- TOC entry 7265 (class 2606 OID 37306)
-- Name: production_batches uq_production_batches_batch_order; Type: CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT uq_production_batches_batch_order UNIQUE (production_batch_id, production_order_id);


--
-- TOC entry 6753 (class 2606 OID 33003)
-- Name: customer_addresses customer_addresses_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_pkey PRIMARY KEY (address_id);


--
-- TOC entry 6788 (class 2606 OID 33322)
-- Name: customer_communications customer_communications_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_pkey PRIMARY KEY (communication_id);


--
-- TOC entry 6784 (class 2606 OID 33262)
-- Name: customer_complaints customer_complaints_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_pkey PRIMARY KEY (complaint_id);


--
-- TOC entry 6751 (class 2606 OID 32979)
-- Name: customer_contacts customer_contacts_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_pkey PRIMARY KEY (contact_id);


--
-- TOC entry 6786 (class 2606 OID 33293)
-- Name: customer_feedback customer_feedback_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_pkey PRIMARY KEY (feedback_id);


--
-- TOC entry 6790 (class 2606 OID 33349)
-- Name: customer_follow_ups customer_follow_ups_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_pkey PRIMARY KEY (follow_up_id);


--
-- TOC entry 6755 (class 2606 OID 33031)
-- Name: customer_orders customer_orders_order_reference_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_order_reference_key UNIQUE (order_reference);


--
-- TOC entry 6757 (class 2606 OID 33029)
-- Name: customer_orders customer_orders_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_pkey PRIMARY KEY (order_id);


--
-- TOC entry 6749 (class 2606 OID 32957)
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (customer_id);


--
-- TOC entry 6799 (class 2606 OID 33452)
-- Name: delivery_attempts delivery_attempts_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_pkey PRIMARY KEY (delivery_attempt_id);


--
-- TOC entry 6805 (class 2606 OID 33506)
-- Name: delivery_confirmations delivery_confirmations_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_pkey PRIMARY KEY (confirmation_id);


--
-- TOC entry 6807 (class 2606 OID 33529)
-- Name: delivery_expenses delivery_expenses_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_pkey PRIMARY KEY (delivery_expense_id);


--
-- TOC entry 6809 (class 2606 OID 33552)
-- Name: delivery_packaging delivery_packaging_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_pkey PRIMARY KEY (delivery_packaging_id);


--
-- TOC entry 6811 (class 2606 OID 33572)
-- Name: delivery_status_history delivery_status_history_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_pkey PRIMARY KEY (delivery_status_history_id);


--
-- TOC entry 6759 (class 2606 OID 33060)
-- Name: meals meals_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.meals
    ADD CONSTRAINT meals_pkey PRIMARY KEY (meal_id);


--
-- TOC entry 6821 (class 2606 OID 33679)
-- Name: order_approvals order_approvals_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_pkey PRIMARY KEY (approval_id);


--
-- TOC entry 6819 (class 2606 OID 33646)
-- Name: order_assignments order_assignments_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_pkey PRIMARY KEY (assignment_id);


--
-- TOC entry 6793 (class 2606 OID 33380)
-- Name: order_audit_log order_audit_log_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_pkey PRIMARY KEY (audit_id);


--
-- TOC entry 6774 (class 2606 OID 33188)
-- Name: order_cancellations order_cancellations_order_id_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_order_id_key UNIQUE (order_id);


--
-- TOC entry 6776 (class 2606 OID 33186)
-- Name: order_cancellations order_cancellations_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_pkey PRIMARY KEY (cancellation_id);


--
-- TOC entry 6778 (class 2606 OID 33217)
-- Name: order_confirmations order_confirmations_order_id_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_order_id_key UNIQUE (order_id);


--
-- TOC entry 6780 (class 2606 OID 33215)
-- Name: order_confirmations order_confirmations_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_pkey PRIMARY KEY (confirmation_id);


--
-- TOC entry 6797 (class 2606 OID 33426)
-- Name: order_deliveries order_deliveries_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_pkey PRIMARY KEY (delivery_id);


--
-- TOC entry 6766 (class 2606 OID 33119)
-- Name: order_delivery_addresses order_delivery_addresses_order_id_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_delivery_addresses
    ADD CONSTRAINT order_delivery_addresses_order_id_key UNIQUE (order_id);


--
-- TOC entry 6768 (class 2606 OID 33117)
-- Name: order_delivery_addresses order_delivery_addresses_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_delivery_addresses
    ADD CONSTRAINT order_delivery_addresses_pkey PRIMARY KEY (order_delivery_address_id);


--
-- TOC entry 6795 (class 2606 OID 33403)
-- Name: order_documents order_documents_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_documents
    ADD CONSTRAINT order_documents_pkey PRIMARY KEY (document_id);


--
-- TOC entry 6813 (class 2606 OID 33594)
-- Name: order_internal_notes order_internal_notes_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_internal_notes
    ADD CONSTRAINT order_internal_notes_pkey PRIMARY KEY (note_id);


--
-- TOC entry 6764 (class 2606 OID 33096)
-- Name: order_item_customisations order_item_customisations_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_item_customisations
    ADD CONSTRAINT order_item_customisations_pkey PRIMARY KEY (customisation_id);


--
-- TOC entry 6762 (class 2606 OID 33072)
-- Name: order_items order_items_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT order_items_pkey PRIMARY KEY (order_item_id);


--
-- TOC entry 6772 (class 2606 OID 33159)
-- Name: order_modification_requests order_modification_requests_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_pkey PRIMARY KEY (modification_id);


--
-- TOC entry 6782 (class 2606 OID 33239)
-- Name: order_price_adjustments order_price_adjustments_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_price_adjustments
    ADD CONSTRAINT order_price_adjustments_pkey PRIMARY KEY (adjustment_id);


--
-- TOC entry 6815 (class 2606 OID 33619)
-- Name: order_priorities order_priorities_order_id_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_order_id_key UNIQUE (order_id);


--
-- TOC entry 6817 (class 2606 OID 33617)
-- Name: order_priorities order_priorities_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_pkey PRIMARY KEY (priority_id);


--
-- TOC entry 6831 (class 2606 OID 33742)
-- Name: order_sources order_sources_order_id_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_order_id_key UNIQUE (order_id);


--
-- TOC entry 6833 (class 2606 OID 33740)
-- Name: order_sources order_sources_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_pkey PRIMARY KEY (order_source_id);


--
-- TOC entry 6770 (class 2606 OID 33134)
-- Name: order_status_history order_status_history_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_status_history
    ADD CONSTRAINT order_status_history_pkey PRIMARY KEY (status_history_id);


--
-- TOC entry 6827 (class 2606 OID 33715)
-- Name: order_tag_assignments order_tag_assignments_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_pkey PRIMARY KEY (order_tag_assignment_id);


--
-- TOC entry 6823 (class 2606 OID 33705)
-- Name: order_tags order_tags_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tags
    ADD CONSTRAINT order_tags_pkey PRIMARY KEY (tag_id);


--
-- TOC entry 6825 (class 2606 OID 33707)
-- Name: order_tags order_tags_tag_name_key; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tags
    ADD CONSTRAINT order_tags_tag_name_key UNIQUE (tag_name);


--
-- TOC entry 6803 (class 2606 OID 33476)
-- Name: returned_meal_inspections returned_meal_inspections_pkey; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_pkey PRIMARY KEY (inspection_id);


--
-- TOC entry 6801 (class 2606 OID 33454)
-- Name: delivery_attempts uq_delivery_attempt_number; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT uq_delivery_attempt_number UNIQUE (delivery_id, attempt_number);


--
-- TOC entry 6829 (class 2606 OID 33717)
-- Name: order_tag_assignments uq_order_tag; Type: CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT uq_order_tag UNIQUE (order_id, tag_id);


--
-- TOC entry 7347 (class 1259 OID 38213)
-- Name: idx_customer_payment_history_payment; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE INDEX idx_customer_payment_history_payment ON finance.customer_payment_status_history USING btree (payment_id, changed_at DESC);


--
-- TOC entry 7344 (class 1259 OID 38153)
-- Name: idx_follow_up_history_followup_changed; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE INDEX idx_follow_up_history_followup_changed ON finance.financial_period_follow_up_history USING btree (follow_up_id, changed_at DESC);


--
-- TOC entry 7339 (class 1259 OID 38115)
-- Name: idx_period_followups_assignee_status; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE INDEX idx_period_followups_assignee_status ON finance.financial_period_follow_ups USING btree (assigned_to, follow_up_status);


--
-- TOC entry 7340 (class 1259 OID 38114)
-- Name: idx_period_followups_closure; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE INDEX idx_period_followups_closure ON finance.financial_period_follow_ups USING btree (period_closure_id);


--
-- TOC entry 7341 (class 1259 OID 38116)
-- Name: idx_period_followups_due_date; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE INDEX idx_period_followups_due_date ON finance.financial_period_follow_ups USING btree (due_date) WHERE ((follow_up_status)::text = ANY ((ARRAY['Open'::character varying, 'In Progress'::character varying])::text[]));


--
-- TOC entry 7333 (class 1259 OID 38080)
-- Name: uq_approval_authority_global; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE UNIQUE INDEX uq_approval_authority_global ON finance.approval_authorities USING btree (employee_id, approval_stage) WHERE (period_closure_id IS NULL);


--
-- TOC entry 7334 (class 1259 OID 38081)
-- Name: uq_approval_authority_period; Type: INDEX; Schema: finance; Owner: postgres
--

CREATE UNIQUE INDEX uq_approval_authority_period ON finance.approval_authorities USING btree (employee_id, approval_stage, period_closure_id) WHERE (period_closure_id IS NOT NULL);


--
-- TOC entry 7266 (class 1259 OID 37388)
-- Name: idx_quality_releases_inspection; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_quality_releases_inspection ON inventory.quality_releases USING btree (inspection_id);


--
-- TOC entry 7267 (class 1259 OID 37387)
-- Name: idx_quality_releases_production_batch; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_quality_releases_production_batch ON inventory.quality_releases USING btree (production_batch_id);


--
-- TOC entry 7268 (class 1259 OID 37390)
-- Name: idx_quality_releases_status; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_quality_releases_status ON inventory.quality_releases USING btree (release_status);


--
-- TOC entry 7269 (class 1259 OID 37389)
-- Name: idx_quality_releases_stock_batch; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_quality_releases_stock_batch ON inventory.quality_releases USING btree (stock_batch_id);


--
-- TOC entry 7270 (class 1259 OID 37391)
-- Name: idx_quality_releases_submitted_at; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_quality_releases_submitted_at ON inventory.quality_releases USING btree (submitted_at);


--
-- TOC entry 7098 (class 1259 OID 37295)
-- Name: idx_stock_movements_batch_item; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE INDEX idx_stock_movements_batch_item ON inventory.stock_movements USING btree (batch_id, item_id);


--
-- TOC entry 7246 (class 1259 OID 37218)
-- Name: uq_active_default_meal_mapping; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE UNIQUE INDEX uq_active_default_meal_mapping ON inventory.meal_inventory_mappings USING btree (meal_id) WHERE ((is_default = true) AND (is_active = true));


--
-- TOC entry 7175 (class 1259 OID 37396)
-- Name: uq_inventory_approval_quality_release; Type: INDEX; Schema: inventory; Owner: postgres
--

CREATE UNIQUE INDEX uq_inventory_approval_quality_release ON inventory.inventory_approvals USING btree (reference_type, reference_id) WHERE ((reference_type)::text = 'Quality Release'::text);


--
-- TOC entry 7222 (class 1259 OID 37279)
-- Name: idx_ingredient_usage_batch; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_ingredient_usage_batch ON production.ingredient_usage USING btree (production_batch_id);


--
-- TOC entry 7253 (class 1259 OID 37272)
-- Name: idx_production_batches_date; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_production_batches_date ON production.production_batches USING btree (production_date);


--
-- TOC entry 7254 (class 1259 OID 37270)
-- Name: idx_production_batches_item; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_production_batches_item ON production.production_batches USING btree (finished_item_id);


--
-- TOC entry 7255 (class 1259 OID 37269)
-- Name: idx_production_batches_order; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_production_batches_order ON production.production_batches USING btree (production_order_id);


--
-- TOC entry 7256 (class 1259 OID 37271)
-- Name: idx_production_batches_recipe; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_production_batches_recipe ON production.production_batches USING btree (recipe_id);


--
-- TOC entry 7257 (class 1259 OID 37273)
-- Name: idx_production_batches_status; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_production_batches_status ON production.production_batches USING btree (production_status);


--
-- TOC entry 7225 (class 1259 OID 37312)
-- Name: idx_quality_inspections_batch; Type: INDEX; Schema: production; Owner: postgres
--

CREATE INDEX idx_quality_inspections_batch ON production.quality_inspections USING btree (production_batch_id);


--
-- TOC entry 6791 (class 1259 OID 38238)
-- Name: idx_order_audit_modification; Type: INDEX; Schema: sales; Owner: postgres
--

CREATE INDEX idx_order_audit_modification ON sales.order_audit_log USING btree (modification_id) WHERE (modification_id IS NOT NULL);


--
-- TOC entry 6760 (class 1259 OID 38244)
-- Name: idx_order_items_modification; Type: INDEX; Schema: sales; Owner: postgres
--

CREATE INDEX idx_order_items_modification ON sales.order_items USING btree (modification_id) WHERE (modification_id IS NOT NULL);


--
-- TOC entry 7894 (class 2620 OID 37782)
-- Name: bank_transaction_corrections trg_apply_approved_bank_transaction_correction; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_apply_approved_bank_transaction_correction AFTER UPDATE ON finance.bank_transaction_corrections FOR EACH ROW WHEN (((new.approval_status)::text = 'Approved'::text)) EXECUTE FUNCTION finance.apply_approved_bank_transaction_correction();


--
-- TOC entry 7904 (class 2620 OID 38040)
-- Name: financial_period_approvals trg_apply_financial_period_approval_status; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_apply_financial_period_approval_status AFTER UPDATE OF approval_status ON finance.financial_period_approvals FOR EACH ROW EXECUTE FUNCTION finance.apply_financial_period_approval_status();


--
-- TOC entry 7882 (class 2620 OID 37866)
-- Name: bank_reconciliation_matches trg_archive_bank_reconciliation_match; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_archive_bank_reconciliation_match BEFORE UPDATE ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.archive_bank_reconciliation_match();


--
-- TOC entry 7897 (class 2620 OID 37814)
-- Name: bank_statement_closure_cycles trg_complete_bank_statement_reclosure; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_complete_bank_statement_reclosure AFTER INSERT ON finance.bank_statement_closure_cycles FOR EACH ROW EXECUTE FUNCTION finance.complete_bank_statement_reclosure();


--
-- TOC entry 7908 (class 2620 OID 38155)
-- Name: financial_period_follow_ups trg_follow_up_resolution_timestamp; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_follow_up_resolution_timestamp BEFORE UPDATE OF follow_up_status ON finance.financial_period_follow_ups FOR EACH ROW EXECUTE FUNCTION finance.set_follow_up_resolution_timestamp();


--
-- TOC entry 7909 (class 2620 OID 38124)
-- Name: financial_period_follow_ups trg_follow_up_updated_at; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_follow_up_updated_at BEFORE UPDATE ON finance.financial_period_follow_ups FOR EACH ROW EXECUTE FUNCTION finance.set_follow_up_updated_at();


--
-- TOC entry 7883 (class 2620 OID 37868)
-- Name: bank_reconciliation_matches trg_guard_bank_reconciliation_match_status; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_guard_bank_reconciliation_match_status BEFORE UPDATE OF matching_status ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.guard_bank_reconciliation_match_status();


--
-- TOC entry 7855 (class 2620 OID 38215)
-- Name: customer_payments trg_log_customer_payment_status_change; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_log_customer_payment_status_change AFTER UPDATE OF payment_status ON finance.customer_payments FOR EACH ROW EXECUTE FUNCTION finance.log_customer_payment_status_change();


--
-- TOC entry 7910 (class 2620 OID 38152)
-- Name: financial_period_follow_ups trg_log_follow_up_status_change; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_log_follow_up_status_change AFTER UPDATE OF follow_up_status ON finance.financial_period_follow_ups FOR EACH ROW EXECUTE FUNCTION finance.log_follow_up_status_change();


--
-- TOC entry 7891 (class 2620 OID 37746)
-- Name: bank_statement_reopenings trg_process_approved_bank_statement_reopening; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_process_approved_bank_statement_reopening AFTER UPDATE ON finance.bank_statement_reopenings FOR EACH ROW WHEN (((new.approval_status)::text = 'Approved'::text)) EXECUTE FUNCTION finance.process_approved_bank_statement_reopening();


--
-- TOC entry 7876 (class 2620 OID 37573)
-- Name: supplier_payment_reversal_approvals trg_process_approved_supplier_payment_reversal; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_process_approved_supplier_payment_reversal AFTER INSERT ON finance.supplier_payment_reversal_approvals FOR EACH ROW EXECUTE FUNCTION finance.process_approved_supplier_payment_reversal();


--
-- TOC entry 7884 (class 2620 OID 37874)
-- Name: bank_reconciliation_matches trg_protect_bank_reconciliation_match_audit_fields; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_reconciliation_match_audit_fields BEFORE UPDATE ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_reconciliation_match_audit_fields();


--
-- TOC entry 7885 (class 2620 OID 37870)
-- Name: bank_reconciliation_matches trg_protect_bank_reconciliation_match_deletion; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_reconciliation_match_deletion BEFORE DELETE ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_reconciliation_match_deletion();


--
-- TOC entry 7900 (class 2620 OID 37864)
-- Name: bank_reconciliation_match_history trg_protect_bank_reconciliation_match_history; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_reconciliation_match_history BEFORE DELETE OR UPDATE ON finance.bank_reconciliation_match_history FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_reconciliation_match_history();


--
-- TOC entry 7886 (class 2620 OID 37872)
-- Name: bank_reconciliation_matches trg_protect_bank_reconciliation_match_identity; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_reconciliation_match_identity BEFORE UPDATE ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_reconciliation_match_identity();


--
-- TOC entry 7888 (class 2620 OID 37715)
-- Name: bank_statement_closures trg_protect_bank_statement_closure; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_statement_closure BEFORE DELETE OR UPDATE ON finance.bank_statement_closures FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_statement_closure();


--
-- TOC entry 7898 (class 2620 OID 37816)
-- Name: bank_statement_closure_cycles trg_protect_bank_statement_closure_cycle; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_statement_closure_cycle BEFORE DELETE OR UPDATE ON finance.bank_statement_closure_cycles FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_statement_closure_cycle();


--
-- TOC entry 7892 (class 2620 OID 37748)
-- Name: bank_statement_reopenings trg_protect_bank_statement_reopening_audit; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_statement_reopening_audit BEFORE DELETE OR UPDATE ON finance.bank_statement_reopenings FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_statement_reopening_audit();


--
-- TOC entry 7895 (class 2620 OID 37784)
-- Name: bank_transaction_corrections trg_protect_bank_transaction_correction_audit; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_transaction_correction_audit BEFORE DELETE OR UPDATE ON finance.bank_transaction_corrections FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_transaction_correction_audit();


--
-- TOC entry 7878 (class 2620 OID 37840)
-- Name: bank_statement_transactions trg_protect_bank_transaction_deletion; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_bank_transaction_deletion BEFORE DELETE ON finance.bank_statement_transactions FOR EACH ROW EXECUTE FUNCTION finance.protect_bank_transaction_deletion();


--
-- TOC entry 7902 (class 2620 OID 37990)
-- Name: financial_period_reconciliation_checklist trg_protect_completed_period_checklist; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_completed_period_checklist BEFORE UPDATE ON finance.financial_period_reconciliation_checklist FOR EACH ROW EXECUTE FUNCTION finance.protect_completed_period_checklist();


--
-- TOC entry 7854 (class 2620 OID 38258)
-- Name: customer_invoices trg_protect_customer_invoice; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_customer_invoice BEFORE UPDATE ON finance.customer_invoices FOR EACH ROW EXECUTE FUNCTION finance.protect_customer_invoice();


--
-- TOC entry 7856 (class 2620 OID 38190)
-- Name: customer_payments trg_protect_customer_payment_verification; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_customer_payment_verification BEFORE UPDATE ON finance.customer_payments FOR EACH ROW EXECUTE FUNCTION finance.protect_customer_payment_verification();


--
-- TOC entry 7901 (class 2620 OID 38042)
-- Name: financial_period_closures trg_protect_financial_period_closure; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_financial_period_closure BEFORE UPDATE OF closure_status ON finance.financial_period_closures FOR EACH ROW EXECUTE FUNCTION finance.protect_financial_period_closure();


--
-- TOC entry 7911 (class 2620 OID 38157)
-- Name: financial_period_follow_ups trg_protect_follow_up_resolution_timestamp; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_follow_up_resolution_timestamp BEFORE UPDATE OF follow_up_status, resolved_at ON finance.financial_period_follow_ups FOR EACH ROW EXECUTE FUNCTION finance.protect_follow_up_resolution_timestamp();


--
-- TOC entry 7860 (class 2620 OID 37514)
-- Name: supplier_payment_approvals trg_protect_paid_payment_approvals; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_paid_payment_approvals BEFORE DELETE OR UPDATE ON finance.supplier_payment_approvals FOR EACH ROW EXECUTE FUNCTION finance.protect_paid_payment_audit_records();


--
-- TOC entry 7863 (class 2620 OID 37515)
-- Name: supplier_payment_evidence trg_protect_paid_payment_evidence; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_paid_payment_evidence BEFORE DELETE OR UPDATE ON finance.supplier_payment_evidence FOR EACH ROW EXECUTE FUNCTION finance.protect_paid_payment_audit_records();


--
-- TOC entry 7903 (class 2620 OID 37996)
-- Name: financial_period_reconciliation_checklist trg_protect_period_control_review_decision; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_period_control_review_decision BEFORE UPDATE ON finance.financial_period_reconciliation_checklist FOR EACH ROW EXECUTE FUNCTION finance.protect_period_control_review_decision();


--
-- TOC entry 7879 (class 2620 OID 37838)
-- Name: bank_statement_transactions trg_protect_reconciled_bank_transaction; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_reconciled_bank_transaction BEFORE UPDATE ON finance.bank_statement_transactions FOR EACH ROW EXECUTE FUNCTION finance.protect_reconciled_bank_transaction();


--
-- TOC entry 7877 (class 2620 OID 37575)
-- Name: supplier_payment_reversal_approvals trg_protect_supplier_payment_reversal_approval; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_supplier_payment_reversal_approval BEFORE DELETE OR UPDATE ON finance.supplier_payment_reversal_approvals FOR EACH ROW EXECUTE FUNCTION finance.protect_supplier_payment_reversal_approval();


--
-- TOC entry 7874 (class 2620 OID 37577)
-- Name: supplier_payment_reversals trg_protect_supplier_payment_reversal_request; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_protect_supplier_payment_reversal_request BEFORE DELETE OR UPDATE ON finance.supplier_payment_reversals FOR EACH ROW EXECUTE FUNCTION finance.protect_supplier_payment_reversal_request();


--
-- TOC entry 7857 (class 2620 OID 38260)
-- Name: customer_payments trg_recalculate_customer_invoice_status; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_recalculate_customer_invoice_status AFTER UPDATE OF payment_status ON finance.customer_payments FOR EACH ROW WHEN (((old.payment_status)::text IS DISTINCT FROM (new.payment_status)::text)) EXECUTE FUNCTION finance.recalculate_customer_invoice_status();


--
-- TOC entry 7861 (class 2620 OID 37517)
-- Name: supplier_payment_approvals trg_sync_approved_payment_details; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_sync_approved_payment_details AFTER INSERT OR UPDATE ON finance.supplier_payment_approvals FOR EACH ROW EXECUTE FUNCTION finance.sync_approved_payment_details();


--
-- TOC entry 7907 (class 2620 OID 38074)
-- Name: approval_authorities trg_validate_approval_authority; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_approval_authority BEFORE INSERT OR UPDATE ON finance.approval_authorities FOR EACH ROW EXECUTE FUNCTION finance.validate_approval_authority();


--
-- TOC entry 7887 (class 2620 OID 37680)
-- Name: bank_reconciliation_matches trg_validate_bank_reconciliation_match; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_reconciliation_match BEFORE INSERT OR UPDATE ON finance.bank_reconciliation_matches FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_reconciliation_match();


--
-- TOC entry 7889 (class 2620 OID 37713)
-- Name: bank_statement_closures trg_validate_bank_statement_closure; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_closure BEFORE INSERT ON finance.bank_statement_closures FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_closure();


--
-- TOC entry 7899 (class 2620 OID 37812)
-- Name: bank_statement_closure_cycles trg_validate_bank_statement_closure_cycle; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_closure_cycle BEFORE INSERT ON finance.bank_statement_closure_cycles FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_closure_cycle();


--
-- TOC entry 7893 (class 2620 OID 37744)
-- Name: bank_statement_reopenings trg_validate_bank_statement_reopening; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_reopening BEFORE INSERT OR UPDATE ON finance.bank_statement_reopenings FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_reopening();


--
-- TOC entry 7890 (class 2620 OID 37846)
-- Name: bank_statement_closures trg_validate_bank_statement_reopening_status; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_reopening_status BEFORE UPDATE OF closure_status ON finance.bank_statement_closures FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_reopening_status();


--
-- TOC entry 7880 (class 2620 OID 37842)
-- Name: bank_statement_transactions trg_validate_bank_statement_transaction_insert; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_transaction_insert BEFORE INSERT ON finance.bank_statement_transactions FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_transaction_insert();


--
-- TOC entry 7881 (class 2620 OID 37844)
-- Name: bank_statement_transactions trg_validate_bank_statement_transaction_update; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_statement_transaction_update BEFORE UPDATE ON finance.bank_statement_transactions FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_statement_transaction_update();


--
-- TOC entry 7896 (class 2620 OID 37780)
-- Name: bank_transaction_corrections trg_validate_bank_transaction_correction; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_bank_transaction_correction BEFORE INSERT OR UPDATE ON finance.bank_transaction_corrections FOR EACH ROW EXECUTE FUNCTION finance.validate_bank_transaction_correction();


--
-- TOC entry 7905 (class 2620 OID 38036)
-- Name: financial_period_approvals trg_validate_financial_period_approval; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_financial_period_approval BEFORE INSERT OR UPDATE ON finance.financial_period_approvals FOR EACH ROW EXECUTE FUNCTION finance.validate_financial_period_approval();


--
-- TOC entry 7906 (class 2620 OID 38044)
-- Name: financial_period_approvals trg_validate_financial_period_approval_sequence; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_financial_period_approval_sequence BEFORE UPDATE OF approval_status ON finance.financial_period_approvals FOR EACH ROW EXECUTE FUNCTION finance.validate_financial_period_approval_sequence();


--
-- TOC entry 7912 (class 2620 OID 38159)
-- Name: financial_period_follow_ups trg_validate_follow_up_reopening; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_follow_up_reopening BEFORE UPDATE OF follow_up_status ON finance.financial_period_follow_ups FOR EACH ROW EXECUTE FUNCTION finance.validate_follow_up_reopening();


--
-- TOC entry 7858 (class 2620 OID 37508)
-- Name: supplier_payments trg_validate_supplier_payment_amount; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_supplier_payment_amount BEFORE INSERT OR UPDATE OF supplier_invoice_id, supplier_id, payment_amount, payment_status ON finance.supplier_payments FOR EACH ROW EXECUTE FUNCTION finance.validate_supplier_payment_amount();


--
-- TOC entry 7862 (class 2620 OID 37512)
-- Name: supplier_payment_approvals trg_validate_supplier_payment_approval; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_supplier_payment_approval BEFORE INSERT OR UPDATE ON finance.supplier_payment_approvals FOR EACH ROW EXECUTE FUNCTION finance.validate_supplier_payment_approval();


--
-- TOC entry 7859 (class 2620 OID 37510)
-- Name: supplier_payments trg_validate_supplier_payment_authorization; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_supplier_payment_authorization BEFORE INSERT OR UPDATE OF payment_status ON finance.supplier_payments FOR EACH ROW EXECUTE FUNCTION finance.validate_supplier_payment_authorization();


--
-- TOC entry 7875 (class 2620 OID 37545)
-- Name: supplier_payment_reversals trg_validate_supplier_payment_reversal; Type: TRIGGER; Schema: finance; Owner: postgres
--

CREATE TRIGGER trg_validate_supplier_payment_reversal BEFORE INSERT ON finance.supplier_payment_reversals FOR EACH ROW EXECUTE FUNCTION finance.validate_supplier_payment_reversal();


--
-- TOC entry 7864 (class 2620 OID 37333)
-- Name: storage_locations trg_refresh_location_stock_availability; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_refresh_location_stock_availability AFTER UPDATE OF allows_available_stock ON inventory.storage_locations FOR EACH ROW EXECUTE FUNCTION inventory.refresh_location_stock_availability();


--
-- TOC entry 7866 (class 2620 OID 37400)
-- Name: inventory_approvals trg_sync_quality_release_approval; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_sync_quality_release_approval AFTER INSERT OR UPDATE OF approval_status ON inventory.inventory_approvals FOR EACH ROW EXECUTE FUNCTION inventory.sync_quality_release_approval();


--
-- TOC entry 7865 (class 2620 OID 37331)
-- Name: stock_balances trg_update_stock_balance_availability; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_update_stock_balance_availability BEFORE INSERT OR UPDATE OF item_id, storage_location_id, quantity_on_hand, quantity_reserved ON inventory.stock_balances FOR EACH ROW EXECUTE FUNCTION inventory.update_stock_balance_availability();


--
-- TOC entry 7867 (class 2620 OID 37398)
-- Name: inventory_approvals trg_validate_quality_release_approval; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_validate_quality_release_approval BEFORE INSERT OR UPDATE ON inventory.inventory_approvals FOR EACH ROW EXECUTE FUNCTION inventory.validate_quality_release_approval();


--
-- TOC entry 7871 (class 2620 OID 37393)
-- Name: quality_releases trg_validate_quality_release_batch; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_validate_quality_release_batch BEFORE INSERT OR UPDATE OF production_batch_id, inspection_id, stock_batch_id ON inventory.quality_releases FOR EACH ROW EXECUTE FUNCTION inventory.validate_quality_release_batch();


--
-- TOC entry 7872 (class 2620 OID 37409)
-- Name: quality_releases trg_validate_quality_release_execution; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_validate_quality_release_execution BEFORE INSERT OR UPDATE ON inventory.quality_releases FOR EACH ROW EXECUTE FUNCTION inventory.validate_quality_release_execution();


--
-- TOC entry 7873 (class 2620 OID 37395)
-- Name: quality_releases trg_validate_quality_release_quantity; Type: TRIGGER; Schema: inventory; Owner: postgres
--

CREATE TRIGGER trg_validate_quality_release_quantity BEFORE INSERT OR UPDATE OF inspection_id, requested_quantity, release_status ON inventory.quality_releases FOR EACH ROW EXECUTE FUNCTION inventory.validate_quality_release_quantity();


--
-- TOC entry 7869 (class 2620 OID 37298)
-- Name: production_batches trg_deduct_batch_ingredients_on_completion; Type: TRIGGER; Schema: production; Owner: postgres
--

CREATE TRIGGER trg_deduct_batch_ingredients_on_completion AFTER UPDATE OF production_status ON production.production_batches FOR EACH ROW WHEN ((((old.production_status)::text IS DISTINCT FROM 'Completed'::text) AND ((new.production_status)::text = 'Completed'::text))) EXECUTE FUNCTION production.deduct_batch_ingredients_on_completion();


--
-- TOC entry 7868 (class 2620 OID 37068)
-- Name: production_orders trg_deduct_ingredients_on_completion; Type: TRIGGER; Schema: production; Owner: postgres
--

CREATE TRIGGER trg_deduct_ingredients_on_completion AFTER UPDATE OF production_status ON production.production_orders FOR EACH ROW EXECUTE FUNCTION production.deduct_ingredients_on_completion();


--
-- TOC entry 7870 (class 2620 OID 37413)
-- Name: production_batches trg_receive_finished_goods_on_completion; Type: TRIGGER; Schema: production; Owner: postgres
--

CREATE TRIGGER trg_receive_finished_goods_on_completion AFTER UPDATE OF production_status ON production.production_batches FOR EACH ROW WHEN ((((old.production_status)::text IS DISTINCT FROM 'Completed'::text) AND ((new.production_status)::text = 'Completed'::text))) EXECUTE FUNCTION production.receive_finished_goods_on_completion();


--
-- TOC entry 7845 (class 2620 OID 38192)
-- Name: customer_orders trg_enforce_order_status_transition; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_enforce_order_status_transition BEFORE UPDATE OF order_status ON sales.customer_orders FOR EACH ROW EXECUTE FUNCTION sales.enforce_order_status_transition();


--
-- TOC entry 7852 (class 2620 OID 38266)
-- Name: order_deliveries trg_log_delivery_status_change; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_log_delivery_status_change AFTER UPDATE OF delivery_status ON sales.order_deliveries FOR EACH ROW WHEN (((old.delivery_status)::text IS DISTINCT FROM (new.delivery_status)::text)) EXECUTE FUNCTION sales.log_delivery_status_change();


--
-- TOC entry 7847 (class 2620 OID 38228)
-- Name: order_items trg_prevent_order_item_deletion_after_progression; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_prevent_order_item_deletion_after_progression BEFORE DELETE ON sales.order_items FOR EACH ROW EXECUTE FUNCTION sales.prevent_order_item_deletion_after_progression();


--
-- TOC entry 7850 (class 2620 OID 38232)
-- Name: order_modification_requests trg_protect_approved_modification_request; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_protect_approved_modification_request BEFORE UPDATE ON sales.order_modification_requests FOR EACH ROW EXECUTE FUNCTION sales.protect_approved_modification_request();


--
-- TOC entry 7848 (class 2620 OID 38247)
-- Name: order_items trg_protect_progressed_order_item_updates; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_protect_progressed_order_item_updates BEFORE UPDATE ON sales.order_items FOR EACH ROW EXECUTE FUNCTION sales.protect_progressed_order_item_updates();


--
-- TOC entry 7853 (class 2620 OID 38263)
-- Name: order_deliveries trg_validate_delivery_workflow; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_validate_delivery_workflow BEFORE INSERT OR UPDATE ON sales.order_deliveries FOR EACH ROW EXECUTE FUNCTION sales.validate_delivery_workflow();


--
-- TOC entry 7849 (class 2620 OID 37228)
-- Name: order_items trg_validate_order_item_mapping; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_validate_order_item_mapping BEFORE INSERT OR UPDATE OF mapping_id, meal_id ON sales.order_items FOR EACH ROW EXECUTE FUNCTION sales.validate_order_item_mapping();


--
-- TOC entry 7846 (class 2620 OID 38226)
-- Name: customer_orders trg_validate_order_items_before_progression; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_validate_order_items_before_progression BEFORE UPDATE OF order_status ON sales.customer_orders FOR EACH ROW EXECUTE FUNCTION sales.validate_order_items_before_progression();


--
-- TOC entry 7851 (class 2620 OID 38230)
-- Name: order_modification_requests trg_validate_order_modification_approval; Type: TRIGGER; Schema: sales; Owner: postgres
--

CREATE TRIGGER trg_validate_order_modification_approval BEFORE INSERT OR UPDATE ON sales.order_modification_requests FOR EACH ROW EXECUTE FUNCTION sales.validate_order_modification_approval();


--
-- TOC entry 7348 (class 2606 OID 32831)
-- Name: departments departments_manager_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.departments
    ADD CONSTRAINT departments_manager_employee_id_fkey FOREIGN KEY (manager_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7349 (class 2606 OID 32821)
-- Name: employees employees_department_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7350 (class 2606 OID 32826)
-- Name: employees employees_organizational_unit_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_organizational_unit_id_fkey FOREIGN KEY (organizational_unit_id) REFERENCES core.organizational_units(organizational_unit_id);


--
-- TOC entry 7351 (class 2606 OID 32836)
-- Name: employees employees_reports_to_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.employees
    ADD CONSTRAINT employees_reports_to_employee_id_fkey FOREIGN KEY (reports_to_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7787 (class 2606 OID 37155)
-- Name: user_accounts user_accounts_employee_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7788 (class 2606 OID 37160)
-- Name: user_accounts user_accounts_role_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: postgres
--

ALTER TABLE ONLY core.user_accounts
    ADD CONSTRAINT user_accounts_role_id_fkey FOREIGN KEY (role_id) REFERENCES core.system_roles(role_id);


--
-- TOC entry 7835 (class 2606 OID 38063)
-- Name: approval_authorities approval_authorities_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7836 (class 2606 OID 38068)
-- Name: approval_authorities approval_authorities_granted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7837 (class 2606 OID 38075)
-- Name: approval_authorities approval_authorities_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.approval_authorities
    ADD CONSTRAINT approval_authorities_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7530 (class 2606 OID 34670)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7531 (class 2606 OID 34660)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_bank_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_bank_reconciliation_id_fkey FOREIGN KEY (bank_reconciliation_id) REFERENCES finance.bank_reconciliations(bank_reconciliation_id);


--
-- TOC entry 7532 (class 2606 OID 34665)
-- Name: bank_reconciliation_adjustments bank_reconciliation_adjustments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_adjustments
    ADD CONSTRAINT bank_reconciliation_adjustments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7809 (class 2606 OID 37624)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_assigned_to_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7810 (class 2606 OID 37619)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7811 (class 2606 OID 37639)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_related_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_related_bank_transaction_id_fkey FOREIGN KEY (related_bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7812 (class 2606 OID 37629)
-- Name: bank_reconciliation_exceptions bank_reconciliation_exceptions_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_exceptions
    ADD CONSTRAINT bank_reconciliation_exceptions_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7825 (class 2606 OID 37858)
-- Name: bank_reconciliation_match_history bank_reconciliation_match_history_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_match_history
    ADD CONSTRAINT bank_reconciliation_match_history_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7813 (class 2606 OID 37664)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7814 (class 2606 OID 37674)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_matched_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_matched_by_fkey FOREIGN KEY (matched_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7815 (class 2606 OID 37669)
-- Name: bank_reconciliation_matches bank_reconciliation_matches_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliation_matches
    ADD CONSTRAINT bank_reconciliation_matches_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7527 (class 2606 OID 34628)
-- Name: bank_reconciliations bank_reconciliations_bank_statement_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_bank_statement_id_fkey FOREIGN KEY (bank_statement_id) REFERENCES finance.bank_statements(bank_statement_id);


--
-- TOC entry 7528 (class 2606 OID 34633)
-- Name: bank_reconciliations bank_reconciliations_performed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_performed_by_fkey FOREIGN KEY (performed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7529 (class 2606 OID 34638)
-- Name: bank_reconciliations bank_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_reconciliations
    ADD CONSTRAINT bank_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7823 (class 2606 OID 37806)
-- Name: bank_statement_closure_cycles bank_statement_closure_cycles_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7824 (class 2606 OID 37801)
-- Name: bank_statement_closure_cycles bank_statement_closure_cycles_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closure_cycles
    ADD CONSTRAINT bank_statement_closure_cycles_closure_id_fkey FOREIGN KEY (closure_id) REFERENCES finance.bank_statement_closures(closure_id);


--
-- TOC entry 7816 (class 2606 OID 37707)
-- Name: bank_statement_closures bank_statement_closures_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_closures
    ADD CONSTRAINT bank_statement_closures_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7525 (class 2606 OID 34603)
-- Name: bank_statement_lines bank_statement_lines_bank_statement_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_bank_statement_id_fkey FOREIGN KEY (bank_statement_id) REFERENCES finance.bank_statements(bank_statement_id);


--
-- TOC entry 7526 (class 2606 OID 34608)
-- Name: bank_statement_lines bank_statement_lines_matched_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_lines
    ADD CONSTRAINT bank_statement_lines_matched_bank_transaction_id_fkey FOREIGN KEY (matched_bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7817 (class 2606 OID 37738)
-- Name: bank_statement_reopenings bank_statement_reopenings_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7818 (class 2606 OID 37733)
-- Name: bank_statement_reopenings bank_statement_reopenings_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7819 (class 2606 OID 37728)
-- Name: bank_statement_reopenings bank_statement_reopenings_statement_reference_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statement_reopenings
    ADD CONSTRAINT bank_statement_reopenings_statement_reference_fkey FOREIGN KEY (statement_reference) REFERENCES finance.bank_statement_closures(statement_reference);


--
-- TOC entry 7523 (class 2606 OID 34577)
-- Name: bank_statements bank_statements_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7524 (class 2606 OID 34582)
-- Name: bank_statements bank_statements_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_statements
    ADD CONSTRAINT bank_statements_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7820 (class 2606 OID 37774)
-- Name: bank_transaction_corrections bank_transaction_corrections_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7821 (class 2606 OID 37764)
-- Name: bank_transaction_corrections bank_transaction_corrections_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_statement_transactions(bank_transaction_id);


--
-- TOC entry 7822 (class 2606 OID 37769)
-- Name: bank_transaction_corrections bank_transaction_corrections_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transaction_corrections
    ADD CONSTRAINT bank_transaction_corrections_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7463 (class 2606 OID 33980)
-- Name: bank_transactions bank_transactions_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7464 (class 2606 OID 33985)
-- Name: bank_transactions bank_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.bank_transactions
    ADD CONSTRAINT bank_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7470 (class 2606 OID 34069)
-- Name: cash_deposits cash_deposits_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7471 (class 2606 OID 34074)
-- Name: cash_deposits cash_deposits_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7472 (class 2606 OID 34079)
-- Name: cash_deposits cash_deposits_deposited_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_deposited_by_fkey FOREIGN KEY (deposited_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7473 (class 2606 OID 34064)
-- Name: cash_deposits cash_deposits_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.cash_reconciliations(reconciliation_id);


--
-- TOC entry 7474 (class 2606 OID 34084)
-- Name: cash_deposits cash_deposits_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_deposits
    ADD CONSTRAINT cash_deposits_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7467 (class 2606 OID 34045)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7468 (class 2606 OID 34040)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_investigated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_investigated_by_fkey FOREIGN KEY (investigated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7469 (class 2606 OID 34035)
-- Name: cash_reconciliation_adjustments cash_reconciliation_adjustments_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliation_adjustments
    ADD CONSTRAINT cash_reconciliation_adjustments_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.cash_reconciliations(reconciliation_id);


--
-- TOC entry 7465 (class 2606 OID 34008)
-- Name: cash_reconciliations cash_reconciliations_counted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_counted_by_fkey FOREIGN KEY (counted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7466 (class 2606 OID 34013)
-- Name: cash_reconciliations cash_reconciliations_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.cash_reconciliations
    ADD CONSTRAINT cash_reconciliations_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7508 (class 2606 OID 34423)
-- Name: chart_of_accounts chart_of_accounts_parent_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.chart_of_accounts
    ADD CONSTRAINT chart_of_accounts_parent_account_id_fkey FOREIGN KEY (parent_account_id) REFERENCES finance.chart_of_accounts(account_id);


--
-- TOC entry 7461 (class 2606 OID 33940)
-- Name: customer_account_statements customer_account_statements_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7462 (class 2606 OID 33945)
-- Name: customer_account_statements customer_account_statements_generated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_account_statements
    ADD CONSTRAINT customer_account_statements_generated_by_fkey FOREIGN KEY (generated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7442 (class 2606 OID 33775)
-- Name: customer_invoices customer_invoices_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7443 (class 2606 OID 33770)
-- Name: customer_invoices customer_invoices_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7444 (class 2606 OID 33780)
-- Name: customer_invoices customer_invoices_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7445 (class 2606 OID 33785)
-- Name: customer_invoices customer_invoices_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_invoices
    ADD CONSTRAINT customer_invoices_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7458 (class 2606 OID 33915)
-- Name: customer_payment_receipts customer_payment_receipts_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7459 (class 2606 OID 33920)
-- Name: customer_payment_receipts customer_payment_receipts_issued_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_issued_by_fkey FOREIGN KEY (issued_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7460 (class 2606 OID 33910)
-- Name: customer_payment_receipts customer_payment_receipts_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_receipts
    ADD CONSTRAINT customer_payment_receipts_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7843 (class 2606 OID 38208)
-- Name: customer_payment_status_history customer_payment_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7844 (class 2606 OID 38203)
-- Name: customer_payment_status_history customer_payment_status_history_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payment_status_history
    ADD CONSTRAINT customer_payment_status_history_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7446 (class 2606 OID 33813)
-- Name: customer_payments customer_payments_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7447 (class 2606 OID 33808)
-- Name: customer_payments customer_payments_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES finance.customer_invoices(invoice_id);


--
-- TOC entry 7448 (class 2606 OID 33818)
-- Name: customer_payments customer_payments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7449 (class 2606 OID 33823)
-- Name: customer_payments customer_payments_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_payments
    ADD CONSTRAINT customer_payments_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7452 (class 2606 OID 33889)
-- Name: customer_refunds customer_refunds_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7453 (class 2606 OID 33874)
-- Name: customer_refunds customer_refunds_customer_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7454 (class 2606 OID 33869)
-- Name: customer_refunds customer_refunds_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES finance.customer_invoices(invoice_id);


--
-- TOC entry 7455 (class 2606 OID 33864)
-- Name: customer_refunds customer_refunds_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7456 (class 2606 OID 33879)
-- Name: customer_refunds customer_refunds_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7457 (class 2606 OID 33884)
-- Name: customer_refunds customer_refunds_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.customer_refunds
    ADD CONSTRAINT customer_refunds_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7504 (class 2606 OID 34400)
-- Name: exchange_rates exchange_rates_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7505 (class 2606 OID 34395)
-- Name: exchange_rates exchange_rates_entered_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_entered_by_fkey FOREIGN KEY (entered_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7506 (class 2606 OID 34385)
-- Name: exchange_rates exchange_rates_from_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_from_currency_id_fkey FOREIGN KEY (from_currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7507 (class 2606 OID 34390)
-- Name: exchange_rates exchange_rates_to_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.exchange_rates
    ADD CONSTRAINT exchange_rates_to_currency_id_fkey FOREIGN KEY (to_currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7483 (class 2606 OID 34180)
-- Name: expense_documents expense_documents_expense_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_expense_payment_id_fkey FOREIGN KEY (expense_payment_id) REFERENCES finance.expense_payments(expense_payment_id);


--
-- TOC entry 7484 (class 2606 OID 34175)
-- Name: expense_documents expense_documents_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_expense_request_id_fkey FOREIGN KEY (expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7485 (class 2606 OID 34185)
-- Name: expense_documents expense_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_documents
    ADD CONSTRAINT expense_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7478 (class 2606 OID 34143)
-- Name: expense_payments expense_payments_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7479 (class 2606 OID 34148)
-- Name: expense_payments expense_payments_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7480 (class 2606 OID 34138)
-- Name: expense_payments expense_payments_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_expense_request_id_fkey FOREIGN KEY (expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7481 (class 2606 OID 34153)
-- Name: expense_payments expense_payments_processed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_processed_by_fkey FOREIGN KEY (processed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7482 (class 2606 OID 34158)
-- Name: expense_payments expense_payments_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_payments
    ADD CONSTRAINT expense_payments_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7475 (class 2606 OID 34119)
-- Name: expense_requests expense_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7476 (class 2606 OID 34109)
-- Name: expense_requests expense_requests_department_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7477 (class 2606 OID 34114)
-- Name: expense_requests expense_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.expense_requests
    ADD CONSTRAINT expense_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7832 (class 2606 OID 38025)
-- Name: financial_period_approvals financial_period_approvals_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7833 (class 2606 OID 38015)
-- Name: financial_period_approvals financial_period_approvals_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7834 (class 2606 OID 38020)
-- Name: financial_period_approvals financial_period_approvals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_approvals
    ADD CONSTRAINT financial_period_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7826 (class 2606 OID 37929)
-- Name: financial_period_closures financial_period_closures_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7827 (class 2606 OID 37919)
-- Name: financial_period_closures financial_period_closures_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7828 (class 2606 OID 37924)
-- Name: financial_period_closures financial_period_closures_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_closures
    ADD CONSTRAINT financial_period_closures_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7841 (class 2606 OID 38146)
-- Name: financial_period_follow_up_history financial_period_follow_up_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7842 (class 2606 OID 38141)
-- Name: financial_period_follow_up_history financial_period_follow_up_history_follow_up_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_up_history
    ADD CONSTRAINT financial_period_follow_up_history_follow_up_id_fkey FOREIGN KEY (follow_up_id) REFERENCES finance.financial_period_follow_ups(follow_up_id);


--
-- TOC entry 7838 (class 2606 OID 38104)
-- Name: financial_period_follow_ups financial_period_follow_ups_assigned_to_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7839 (class 2606 OID 38099)
-- Name: financial_period_follow_ups financial_period_follow_ups_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7840 (class 2606 OID 38109)
-- Name: financial_period_follow_ups financial_period_follow_ups_raised_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_follow_ups
    ADD CONSTRAINT financial_period_follow_ups_raised_by_fkey FOREIGN KEY (raised_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7829 (class 2606 OID 37947)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklis_period_closure_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklis_period_closure_id_fkey FOREIGN KEY (period_closure_id) REFERENCES finance.financial_period_closures(period_closure_id);


--
-- TOC entry 7830 (class 2606 OID 37952)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklist_completed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_completed_by_fkey FOREIGN KEY (completed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7831 (class 2606 OID 37957)
-- Name: financial_period_reconciliation_checklist financial_period_reconciliation_checklist_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_period_reconciliation_checklist
    ADD CONSTRAINT financial_period_reconciliation_checklist_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7509 (class 2606 OID 34447)
-- Name: financial_periods financial_periods_closed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_closed_by_fkey FOREIGN KEY (closed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7510 (class 2606 OID 34442)
-- Name: financial_periods financial_periods_created_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7511 (class 2606 OID 34452)
-- Name: financial_periods financial_periods_reopened_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.financial_periods
    ADD CONSTRAINT financial_periods_reopened_by_fkey FOREIGN KEY (reopened_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7566 (class 2606 OID 35032)
-- Name: goods_received_note_items goods_received_note_items_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_grn_id_fkey FOREIGN KEY (grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7567 (class 2606 OID 35037)
-- Name: goods_received_note_items goods_received_note_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_note_items
    ADD CONSTRAINT goods_received_note_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7563 (class 2606 OID 35001)
-- Name: goods_received_notes goods_received_notes_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7564 (class 2606 OID 35011)
-- Name: goods_received_notes goods_received_notes_received_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7565 (class 2606 OID 35006)
-- Name: goods_received_notes goods_received_notes_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.goods_received_notes
    ADD CONSTRAINT goods_received_notes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7512 (class 2606 OID 34482)
-- Name: journal_entries journal_entries_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7513 (class 2606 OID 34472)
-- Name: journal_entries journal_entries_financial_period_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_financial_period_id_fkey FOREIGN KEY (financial_period_id) REFERENCES finance.financial_periods(financial_period_id);


--
-- TOC entry 7514 (class 2606 OID 34487)
-- Name: journal_entries journal_entries_posted_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_posted_by_fkey FOREIGN KEY (posted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7515 (class 2606 OID 34477)
-- Name: journal_entries journal_entries_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entries
    ADD CONSTRAINT journal_entries_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7516 (class 2606 OID 34518)
-- Name: journal_entry_lines journal_entry_lines_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_account_id_fkey FOREIGN KEY (account_id) REFERENCES finance.chart_of_accounts(account_id);


--
-- TOC entry 7517 (class 2606 OID 34523)
-- Name: journal_entry_lines journal_entry_lines_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7518 (class 2606 OID 34513)
-- Name: journal_entry_lines journal_entry_lines_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_entry_lines
    ADD CONSTRAINT journal_entry_lines_journal_entry_id_fkey FOREIGN KEY (journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7519 (class 2606 OID 34558)
-- Name: journal_reversals journal_reversals_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7520 (class 2606 OID 34543)
-- Name: journal_reversals journal_reversals_original_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_original_journal_entry_id_fkey FOREIGN KEY (original_journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7521 (class 2606 OID 34553)
-- Name: journal_reversals journal_reversals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7522 (class 2606 OID 34548)
-- Name: journal_reversals journal_reversals_reversal_journal_entry_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.journal_reversals
    ADD CONSTRAINT journal_reversals_reversal_journal_entry_id_fkey FOREIGN KEY (reversal_journal_entry_id) REFERENCES finance.journal_entries(journal_entry_id);


--
-- TOC entry 7450 (class 2606 OID 33839)
-- Name: payment_evidence payment_evidence_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES finance.customer_payments(payment_id);


--
-- TOC entry 7451 (class 2606 OID 33844)
-- Name: payment_evidence payment_evidence_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.payment_evidence
    ADD CONSTRAINT payment_evidence_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7496 (class 2606 OID 34304)
-- Name: petty_cash_claim_documents petty_cash_claim_documents_claim_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_claim_id_fkey FOREIGN KEY (claim_id) REFERENCES finance.petty_cash_expense_claims(claim_id);


--
-- TOC entry 7497 (class 2606 OID 34309)
-- Name: petty_cash_claim_documents petty_cash_claim_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_claim_documents
    ADD CONSTRAINT petty_cash_claim_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7492 (class 2606 OID 34282)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7493 (class 2606 OID 34272)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7494 (class 2606 OID 34277)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_petty_cash_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_petty_cash_transaction_id_fkey FOREIGN KEY (petty_cash_transaction_id) REFERENCES finance.petty_cash_transactions(petty_cash_transaction_id);


--
-- TOC entry 7495 (class 2606 OID 34287)
-- Name: petty_cash_expense_claims petty_cash_expense_claims_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_expense_claims
    ADD CONSTRAINT petty_cash_expense_claims_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7486 (class 2606 OID 34209)
-- Name: petty_cash_funds petty_cash_funds_custodian_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_funds
    ADD CONSTRAINT petty_cash_funds_custodian_employee_id_fkey FOREIGN KEY (custodian_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7498 (class 2606 OID 34348)
-- Name: petty_cash_replenishments petty_cash_replenishments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7499 (class 2606 OID 34333)
-- Name: petty_cash_replenishments petty_cash_replenishments_bank_account_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_bank_account_id_fkey FOREIGN KEY (bank_account_id) REFERENCES finance.company_bank_accounts(bank_account_id);


--
-- TOC entry 7500 (class 2606 OID 34338)
-- Name: petty_cash_replenishments petty_cash_replenishments_bank_transaction_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_bank_transaction_id_fkey FOREIGN KEY (bank_transaction_id) REFERENCES finance.bank_transactions(bank_transaction_id);


--
-- TOC entry 7501 (class 2606 OID 34328)
-- Name: petty_cash_replenishments petty_cash_replenishments_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7502 (class 2606 OID 34353)
-- Name: petty_cash_replenishments petty_cash_replenishments_processed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_processed_by_fkey FOREIGN KEY (processed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7503 (class 2606 OID 34343)
-- Name: petty_cash_replenishments petty_cash_replenishments_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_replenishments
    ADD CONSTRAINT petty_cash_replenishments_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7487 (class 2606 OID 34251)
-- Name: petty_cash_transactions petty_cash_transactions_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7488 (class 2606 OID 34231)
-- Name: petty_cash_transactions petty_cash_transactions_petty_cash_fund_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_petty_cash_fund_id_fkey FOREIGN KEY (petty_cash_fund_id) REFERENCES finance.petty_cash_funds(petty_cash_fund_id);


--
-- TOC entry 7489 (class 2606 OID 34246)
-- Name: petty_cash_transactions petty_cash_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7490 (class 2606 OID 34236)
-- Name: petty_cash_transactions petty_cash_transactions_related_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_related_employee_id_fkey FOREIGN KEY (related_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7491 (class 2606 OID 34241)
-- Name: petty_cash_transactions petty_cash_transactions_related_expense_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.petty_cash_transactions
    ADD CONSTRAINT petty_cash_transactions_related_expense_request_id_fkey FOREIGN KEY (related_expense_request_id) REFERENCES finance.expense_requests(expense_request_id);


--
-- TOC entry 7561 (class 2606 OID 34980)
-- Name: purchase_order_approvals purchase_order_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7562 (class 2606 OID 34975)
-- Name: purchase_order_approvals purchase_order_approvals_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_approvals
    ADD CONSTRAINT purchase_order_approvals_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7559 (class 2606 OID 34955)
-- Name: purchase_order_items purchase_order_items_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7560 (class 2606 OID 34960)
-- Name: purchase_order_items purchase_order_items_purchase_request_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_order_items
    ADD CONSTRAINT purchase_order_items_purchase_request_item_id_fkey FOREIGN KEY (purchase_request_item_id) REFERENCES finance.purchase_request_items(purchase_request_item_id);


--
-- TOC entry 7553 (class 2606 OID 34934)
-- Name: purchase_orders purchase_orders_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7554 (class 2606 OID 34924)
-- Name: purchase_orders purchase_orders_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7555 (class 2606 OID 34929)
-- Name: purchase_orders purchase_orders_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7556 (class 2606 OID 34909)
-- Name: purchase_orders purchase_orders_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7557 (class 2606 OID 34919)
-- Name: purchase_orders purchase_orders_selection_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_selection_id_fkey FOREIGN KEY (selection_id) REFERENCES finance.supplier_selections(selection_id);


--
-- TOC entry 7558 (class 2606 OID 34914)
-- Name: purchase_orders purchase_orders_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_orders
    ADD CONSTRAINT purchase_orders_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7541 (class 2606 OID 34788)
-- Name: purchase_request_items purchase_request_items_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_request_items
    ADD CONSTRAINT purchase_request_items_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7538 (class 2606 OID 34768)
-- Name: purchase_requests purchase_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7539 (class 2606 OID 34758)
-- Name: purchase_requests purchase_requests_department_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7540 (class 2606 OID 34763)
-- Name: purchase_requests purchase_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.purchase_requests
    ADD CONSTRAINT purchase_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7602 (class 2606 OID 35376)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7603 (class 2606 OID 35381)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7604 (class 2606 OID 35371)
-- Name: supplier_account_reconciliations supplier_account_reconciliations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_reconciliations
    ADD CONSTRAINT supplier_account_reconciliations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7596 (class 2606 OID 35341)
-- Name: supplier_account_transactions supplier_account_transactions_credit_note_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_credit_note_id_fkey FOREIGN KEY (credit_note_id) REFERENCES finance.supplier_credit_notes(credit_note_id);


--
-- TOC entry 7597 (class 2606 OID 35346)
-- Name: supplier_account_transactions supplier_account_transactions_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7598 (class 2606 OID 35351)
-- Name: supplier_account_transactions supplier_account_transactions_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7599 (class 2606 OID 35326)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7600 (class 2606 OID 35331)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7601 (class 2606 OID 35336)
-- Name: supplier_account_transactions supplier_account_transactions_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_account_transactions
    ADD CONSTRAINT supplier_account_transactions_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7636 (class 2606 OID 35734)
-- Name: supplier_branch_contacts supplier_branch_contacts_supplier_branch_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branch_contacts
    ADD CONSTRAINT supplier_branch_contacts_supplier_branch_id_fkey FOREIGN KEY (supplier_branch_id) REFERENCES finance.supplier_branches(supplier_branch_id);


--
-- TOC entry 7635 (class 2606 OID 35716)
-- Name: supplier_branches supplier_branches_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_branches
    ADD CONSTRAINT supplier_branches_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7625 (class 2606 OID 35627)
-- Name: supplier_communications supplier_communications_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7626 (class 2606 OID 35622)
-- Name: supplier_communications supplier_communications_related_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_related_contract_id_fkey FOREIGN KEY (related_contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7627 (class 2606 OID 35617)
-- Name: supplier_communications supplier_communications_related_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_related_purchase_order_id_fkey FOREIGN KEY (related_purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7628 (class 2606 OID 35612)
-- Name: supplier_communications supplier_communications_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_communications
    ADD CONSTRAINT supplier_communications_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7535 (class 2606 OID 34714)
-- Name: supplier_contacts supplier_contacts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contacts
    ADD CONSTRAINT supplier_contacts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7618 (class 2606 OID 35529)
-- Name: supplier_contract_items supplier_contract_items_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_items
    ADD CONSTRAINT supplier_contract_items_contract_id_fkey FOREIGN KEY (contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7619 (class 2606 OID 35549)
-- Name: supplier_contract_renewals supplier_contract_renewals_contract_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_contract_id_fkey FOREIGN KEY (contract_id) REFERENCES finance.supplier_contracts(contract_id);


--
-- TOC entry 7620 (class 2606 OID 35554)
-- Name: supplier_contract_renewals supplier_contract_renewals_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7621 (class 2606 OID 35559)
-- Name: supplier_contract_renewals supplier_contract_renewals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contract_renewals
    ADD CONSTRAINT supplier_contract_renewals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7614 (class 2606 OID 35509)
-- Name: supplier_contracts supplier_contracts_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7615 (class 2606 OID 35499)
-- Name: supplier_contracts supplier_contracts_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7616 (class 2606 OID 35504)
-- Name: supplier_contracts supplier_contracts_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7617 (class 2606 OID 35494)
-- Name: supplier_contracts supplier_contracts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_contracts
    ADD CONSTRAINT supplier_contracts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7609 (class 2606 OID 35458)
-- Name: supplier_corrective_actions supplier_corrective_actions_related_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_related_grn_id_fkey FOREIGN KEY (related_grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7610 (class 2606 OID 35463)
-- Name: supplier_corrective_actions supplier_corrective_actions_related_inspection_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_related_inspection_id_fkey FOREIGN KEY (related_inspection_id) REFERENCES finance.supplier_delivery_inspections(inspection_id);


--
-- TOC entry 7611 (class 2606 OID 35473)
-- Name: supplier_corrective_actions supplier_corrective_actions_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7612 (class 2606 OID 35468)
-- Name: supplier_corrective_actions supplier_corrective_actions_responsible_employee_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_responsible_employee_id_fkey FOREIGN KEY (responsible_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7613 (class 2606 OID 35453)
-- Name: supplier_corrective_actions supplier_corrective_actions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_corrective_actions
    ADD CONSTRAINT supplier_corrective_actions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7594 (class 2606 OID 35300)
-- Name: supplier_credit_note_items supplier_credit_note_items_credit_note_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_credit_note_id_fkey FOREIGN KEY (credit_note_id) REFERENCES finance.supplier_credit_notes(credit_note_id);


--
-- TOC entry 7595 (class 2606 OID 35305)
-- Name: supplier_credit_note_items supplier_credit_note_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_note_items
    ADD CONSTRAINT supplier_credit_note_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7589 (class 2606 OID 35278)
-- Name: supplier_credit_notes supplier_credit_notes_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7590 (class 2606 OID 35268)
-- Name: supplier_credit_notes supplier_credit_notes_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7591 (class 2606 OID 35273)
-- Name: supplier_credit_notes supplier_credit_notes_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7592 (class 2606 OID 35258)
-- Name: supplier_credit_notes supplier_credit_notes_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7593 (class 2606 OID 35263)
-- Name: supplier_credit_notes supplier_credit_notes_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_credit_notes
    ADD CONSTRAINT supplier_credit_notes_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7568 (class 2606 OID 35054)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_grn_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_grn_id_fkey FOREIGN KEY (grn_id) REFERENCES finance.goods_received_notes(grn_id);


--
-- TOC entry 7569 (class 2606 OID 35059)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_grn_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_grn_item_id_fkey FOREIGN KEY (grn_item_id) REFERENCES finance.goods_received_note_items(grn_item_id);


--
-- TOC entry 7570 (class 2606 OID 35064)
-- Name: supplier_delivery_inspections supplier_delivery_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_inspections
    ADD CONSTRAINT supplier_delivery_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7637 (class 2606 OID 35762)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7638 (class 2606 OID 35767)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7639 (class 2606 OID 35757)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_supplier_branch_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_supplier_branch_id_fkey FOREIGN KEY (supplier_branch_id) REFERENCES finance.supplier_branches(supplier_branch_id);


--
-- TOC entry 7640 (class 2606 OID 35752)
-- Name: supplier_delivery_schedules supplier_delivery_schedules_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_schedules
    ADD CONSTRAINT supplier_delivery_schedules_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7571 (class 2606 OID 35089)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_grn_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_grn_item_id_fkey FOREIGN KEY (grn_item_id) REFERENCES finance.goods_received_note_items(grn_item_id);


--
-- TOC entry 7572 (class 2606 OID 35084)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7573 (class 2606 OID 35094)
-- Name: supplier_delivery_shortages supplier_delivery_shortages_reported_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_delivery_shortages
    ADD CONSTRAINT supplier_delivery_shortages_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7622 (class 2606 OID 35578)
-- Name: supplier_documents supplier_documents_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7623 (class 2606 OID 35588)
-- Name: supplier_documents supplier_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7624 (class 2606 OID 35583)
-- Name: supplier_documents supplier_documents_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_documents
    ADD CONSTRAINT supplier_documents_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7536 (class 2606 OID 34736)
-- Name: supplier_evaluations supplier_evaluations_evaluated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_evaluated_by_fkey FOREIGN KEY (evaluated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7537 (class 2606 OID 34731)
-- Name: supplier_evaluations supplier_evaluations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_evaluations
    ADD CONSTRAINT supplier_evaluations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7578 (class 2606 OID 35153)
-- Name: supplier_invoice_items supplier_invoice_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7579 (class 2606 OID 35148)
-- Name: supplier_invoice_items supplier_invoice_items_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoice_items
    ADD CONSTRAINT supplier_invoice_items_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7574 (class 2606 OID 35126)
-- Name: supplier_invoices supplier_invoices_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7575 (class 2606 OID 35121)
-- Name: supplier_invoices supplier_invoices_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7576 (class 2606 OID 35116)
-- Name: supplier_invoices supplier_invoices_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7577 (class 2606 OID 35131)
-- Name: supplier_invoices supplier_invoices_verified_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_invoices
    ADD CONSTRAINT supplier_invoices_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7585 (class 2606 OID 35214)
-- Name: supplier_payment_approvals supplier_payment_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7586 (class 2606 OID 35209)
-- Name: supplier_payment_approvals supplier_payment_approvals_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_approvals
    ADD CONSTRAINT supplier_payment_approvals_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7587 (class 2606 OID 35230)
-- Name: supplier_payment_evidence supplier_payment_evidence_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7588 (class 2606 OID 35235)
-- Name: supplier_payment_evidence supplier_payment_evidence_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_evidence
    ADD CONSTRAINT supplier_payment_evidence_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7807 (class 2606 OID 37567)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_action_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_action_by_fkey FOREIGN KEY (action_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7808 (class 2606 OID 37562)
-- Name: supplier_payment_reversal_approvals supplier_payment_reversal_approvals_reversal_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversal_approvals
    ADD CONSTRAINT supplier_payment_reversal_approvals_reversal_id_fkey FOREIGN KEY (reversal_id) REFERENCES finance.supplier_payment_reversals(reversal_id);


--
-- TOC entry 7805 (class 2606 OID 37539)
-- Name: supplier_payment_reversals supplier_payment_reversals_recorded_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7806 (class 2606 OID 37534)
-- Name: supplier_payment_reversals supplier_payment_reversals_supplier_payment_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payment_reversals
    ADD CONSTRAINT supplier_payment_reversals_supplier_payment_id_fkey FOREIGN KEY (supplier_payment_id) REFERENCES finance.supplier_payments(supplier_payment_id);


--
-- TOC entry 7580 (class 2606 OID 35194)
-- Name: supplier_payments supplier_payments_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7581 (class 2606 OID 35184)
-- Name: supplier_payments supplier_payments_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7582 (class 2606 OID 35189)
-- Name: supplier_payments supplier_payments_prepared_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7583 (class 2606 OID 35179)
-- Name: supplier_payments supplier_payments_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7584 (class 2606 OID 35174)
-- Name: supplier_payments supplier_payments_supplier_invoice_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_payments
    ADD CONSTRAINT supplier_payments_supplier_invoice_id_fkey FOREIGN KEY (supplier_invoice_id) REFERENCES finance.supplier_invoices(supplier_invoice_id);


--
-- TOC entry 7607 (class 2606 OID 35430)
-- Name: supplier_performance_reviews supplier_performance_reviews_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7608 (class 2606 OID 35425)
-- Name: supplier_performance_reviews supplier_performance_reviews_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_performance_reviews
    ADD CONSTRAINT supplier_performance_reviews_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7546 (class 2606 OID 34848)
-- Name: supplier_quotation_items supplier_quotation_items_purchase_request_item_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_purchase_request_item_id_fkey FOREIGN KEY (purchase_request_item_id) REFERENCES finance.purchase_request_items(purchase_request_item_id);


--
-- TOC entry 7547 (class 2606 OID 34843)
-- Name: supplier_quotation_items supplier_quotation_items_quotation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotation_items
    ADD CONSTRAINT supplier_quotation_items_quotation_id_fkey FOREIGN KEY (quotation_id) REFERENCES finance.supplier_quotations(quotation_id);


--
-- TOC entry 7542 (class 2606 OID 34818)
-- Name: supplier_quotations supplier_quotations_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7543 (class 2606 OID 34808)
-- Name: supplier_quotations supplier_quotations_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7544 (class 2606 OID 34823)
-- Name: supplier_quotations supplier_quotations_received_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7545 (class 2606 OID 34813)
-- Name: supplier_quotations supplier_quotations_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_quotations
    ADD CONSTRAINT supplier_quotations_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7605 (class 2606 OID 35400)
-- Name: supplier_reconciliation_discrepancies supplier_reconciliation_discrepancies_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES finance.supplier_account_reconciliations(reconciliation_id);


--
-- TOC entry 7606 (class 2606 OID 35405)
-- Name: supplier_reconciliation_discrepancies supplier_reconciliation_discrepancies_resolved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_reconciliation_discrepancies
    ADD CONSTRAINT supplier_reconciliation_discrepancies_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7631 (class 2606 OID 35689)
-- Name: supplier_restrictions supplier_restrictions_approved_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7632 (class 2606 OID 35694)
-- Name: supplier_restrictions supplier_restrictions_reinstated_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_reinstated_by_fkey FOREIGN KEY (reinstated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7633 (class 2606 OID 35684)
-- Name: supplier_restrictions supplier_restrictions_requested_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7634 (class 2606 OID 35679)
-- Name: supplier_restrictions supplier_restrictions_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_restrictions
    ADD CONSTRAINT supplier_restrictions_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7629 (class 2606 OID 35657)
-- Name: supplier_risk_assessments supplier_risk_assessments_assessed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_assessed_by_fkey FOREIGN KEY (assessed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7630 (class 2606 OID 35652)
-- Name: supplier_risk_assessments supplier_risk_assessments_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_risk_assessments
    ADD CONSTRAINT supplier_risk_assessments_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7548 (class 2606 OID 34869)
-- Name: supplier_selections supplier_selections_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7549 (class 2606 OID 34874)
-- Name: supplier_selections supplier_selections_quotation_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_quotation_id_fkey FOREIGN KEY (quotation_id) REFERENCES finance.supplier_quotations(quotation_id);


--
-- TOC entry 7550 (class 2606 OID 34889)
-- Name: supplier_selections supplier_selections_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7551 (class 2606 OID 34884)
-- Name: supplier_selections supplier_selections_selected_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_selected_by_fkey FOREIGN KEY (selected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7552 (class 2606 OID 34879)
-- Name: supplier_selections supplier_selections_supplier_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.supplier_selections
    ADD CONSTRAINT supplier_selections_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7533 (class 2606 OID 34698)
-- Name: suppliers suppliers_created_by_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7534 (class 2606 OID 34693)
-- Name: suppliers suppliers_currency_id_fkey; Type: FK CONSTRAINT; Schema: finance; Owner: postgres
--

ALTER TABLE ONLY finance.suppliers
    ADD CONSTRAINT suppliers_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7352 (class 2606 OID 32856)
-- Name: employee_attendance employee_attendance_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7353 (class 2606 OID 32861)
-- Name: employee_attendance employee_attendance_recorded_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_attendance
    ADD CONSTRAINT employee_attendance_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7354 (class 2606 OID 32885)
-- Name: employee_leave_requests employee_leave_requests_approved_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7355 (class 2606 OID 32880)
-- Name: employee_leave_requests employee_leave_requests_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_leave_requests
    ADD CONSTRAINT employee_leave_requests_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7356 (class 2606 OID 32916)
-- Name: employee_payroll employee_payroll_approved_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7357 (class 2606 OID 32906)
-- Name: employee_payroll employee_payroll_employee_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7358 (class 2606 OID 32911)
-- Name: employee_payroll employee_payroll_prepared_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.employee_payroll
    ADD CONSTRAINT employee_payroll_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7359 (class 2606 OID 32934)
-- Name: salary_payments salary_payments_payroll_id_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_payroll_id_fkey FOREIGN KEY (payroll_id) REFERENCES hr.employee_payroll(payroll_id);


--
-- TOC entry 7360 (class 2606 OID 32939)
-- Name: salary_payments salary_payments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: hr; Owner: postgres
--

ALTER TABLE ONLY hr.salary_payments
    ADD CONSTRAINT salary_payments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7668 (class 2606 OID 36097)
-- Name: batch_storage batch_storage_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7669 (class 2606 OID 36102)
-- Name: batch_storage batch_storage_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.batch_storage
    ADD CONSTRAINT batch_storage_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7755 (class 2606 OID 36865)
-- Name: cycle_count_schedules cycle_count_schedules_assigned_to_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7756 (class 2606 OID 36855)
-- Name: cycle_count_schedules cycle_count_schedules_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7757 (class 2606 OID 36860)
-- Name: cycle_count_schedules cycle_count_schedules_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.cycle_count_schedules
    ADD CONSTRAINT cycle_count_schedules_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7712 (class 2606 OID 36495)
-- Name: expired_stock expired_stock_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7713 (class 2606 OID 36470)
-- Name: expired_stock expired_stock_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7714 (class 2606 OID 36485)
-- Name: expired_stock expired_stock_identified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_identified_by_fkey FOREIGN KEY (identified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7715 (class 2606 OID 36475)
-- Name: expired_stock expired_stock_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7716 (class 2606 OID 36480)
-- Name: expired_stock expired_stock_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7717 (class 2606 OID 36490)
-- Name: expired_stock expired_stock_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expired_stock
    ADD CONSTRAINT expired_stock_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7744 (class 2606 OID 36762)
-- Name: expiry_monitoring expiry_monitoring_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7745 (class 2606 OID 36752)
-- Name: expiry_monitoring expiry_monitoring_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7746 (class 2606 OID 36757)
-- Name: expiry_monitoring expiry_monitoring_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.expiry_monitoring
    ADD CONSTRAINT expiry_monitoring_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7789 (class 2606 OID 37213)
-- Name: meal_inventory_mappings fk_meal_inventory_mapping_item; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT fk_meal_inventory_mapping_item FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7790 (class 2606 OID 37208)
-- Name: meal_inventory_mappings fk_meal_inventory_mapping_meal; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.meal_inventory_mappings
    ADD CONSTRAINT fk_meal_inventory_mapping_meal FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7796 (class 2606 OID 37382)
-- Name: quality_releases fk_quality_release_approval; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_approval FOREIGN KEY (inventory_approval_id) REFERENCES inventory.inventory_approvals(inventory_approval_id);


--
-- TOC entry 7797 (class 2606 OID 37367)
-- Name: quality_releases fk_quality_release_destination_location; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_destination_location FOREIGN KEY (destination_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7798 (class 2606 OID 37377)
-- Name: quality_releases fk_quality_release_executed_by; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_executed_by FOREIGN KEY (executed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7799 (class 2606 OID 37352)
-- Name: quality_releases fk_quality_release_inspection; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_inspection FOREIGN KEY (inspection_id) REFERENCES production.quality_inspections(inspection_id);


--
-- TOC entry 7800 (class 2606 OID 37347)
-- Name: quality_releases fk_quality_release_production_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7801 (class 2606 OID 37362)
-- Name: quality_releases fk_quality_release_source_location; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_source_location FOREIGN KEY (source_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7802 (class 2606 OID 37357)
-- Name: quality_releases fk_quality_release_stock_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_stock_batch FOREIGN KEY (stock_batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7803 (class 2606 OID 37372)
-- Name: quality_releases fk_quality_release_submitted_by; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT fk_quality_release_submitted_by FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7665 (class 2606 OID 37321)
-- Name: stock_batches fk_stock_batches_production_batch; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT fk_stock_batches_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7651 (class 2606 OID 37290)
-- Name: stock_movements fk_stock_movement_batch_item; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT fk_stock_movement_batch_item FOREIGN KEY (batch_id, item_id) REFERENCES inventory.stock_batches(batch_id, item_id);


--
-- TOC entry 7659 (class 2606 OID 36020)
-- Name: goods_receipt_items goods_receipt_items_goods_receipt_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_goods_receipt_id_fkey FOREIGN KEY (goods_receipt_id) REFERENCES inventory.goods_receipts(goods_receipt_id);


--
-- TOC entry 7660 (class 2606 OID 36030)
-- Name: goods_receipt_items goods_receipt_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7661 (class 2606 OID 36025)
-- Name: goods_receipt_items goods_receipt_items_purchase_order_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_purchase_order_item_id_fkey FOREIGN KEY (purchase_order_item_id) REFERENCES finance.purchase_order_items(purchase_order_item_id);


--
-- TOC entry 7662 (class 2606 OID 36035)
-- Name: goods_receipt_items goods_receipt_items_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipt_items
    ADD CONSTRAINT goods_receipt_items_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7656 (class 2606 OID 35991)
-- Name: goods_receipts goods_receipts_purchase_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_purchase_order_id_fkey FOREIGN KEY (purchase_order_id) REFERENCES finance.purchase_orders(purchase_order_id);


--
-- TOC entry 7657 (class 2606 OID 36001)
-- Name: goods_receipts goods_receipts_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7658 (class 2606 OID 35996)
-- Name: goods_receipts goods_receipts_supplier_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.goods_receipts
    ADD CONSTRAINT goods_receipts_supplier_id_fkey FOREIGN KEY (supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7731 (class 2606 OID 36628)
-- Name: inventory_approvals inventory_approvals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7732 (class 2606 OID 36623)
-- Name: inventory_approvals inventory_approvals_submitted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_approvals
    ADD CONSTRAINT inventory_approvals_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7733 (class 2606 OID 36643)
-- Name: inventory_audit_logs inventory_audit_logs_changed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_audit_logs
    ADD CONSTRAINT inventory_audit_logs_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7730 (class 2606 OID 36603)
-- Name: inventory_documents inventory_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_documents
    ADD CONSTRAINT inventory_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7739 (class 2606 OID 36732)
-- Name: inventory_valuations inventory_valuations_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7740 (class 2606 OID 36722)
-- Name: inventory_valuations inventory_valuations_currency_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7741 (class 2606 OID 36712)
-- Name: inventory_valuations inventory_valuations_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7742 (class 2606 OID 36727)
-- Name: inventory_valuations inventory_valuations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7743 (class 2606 OID 36717)
-- Name: inventory_valuations inventory_valuations_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.inventory_valuations
    ADD CONSTRAINT inventory_valuations_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7736 (class 2606 OID 36688)
-- Name: item_costs item_costs_currency_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_currency_id_fkey FOREIGN KEY (currency_id) REFERENCES finance.currencies(currency_id);


--
-- TOC entry 7737 (class 2606 OID 36683)
-- Name: item_costs item_costs_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7738 (class 2606 OID 36693)
-- Name: item_costs item_costs_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_costs
    ADD CONSTRAINT item_costs_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7734 (class 2606 OID 36663)
-- Name: item_reorder_settings item_reorder_settings_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7735 (class 2606 OID 36668)
-- Name: item_reorder_settings item_reorder_settings_preferred_supplier_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_reorder_settings
    ADD CONSTRAINT item_reorder_settings_preferred_supplier_id_fkey FOREIGN KEY (preferred_supplier_id) REFERENCES finance.suppliers(supplier_id);


--
-- TOC entry 7645 (class 2606 OID 35871)
-- Name: item_unit_conversions item_unit_conversions_from_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_from_unit_id_fkey FOREIGN KEY (from_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7646 (class 2606 OID 35866)
-- Name: item_unit_conversions item_unit_conversions_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7647 (class 2606 OID 35876)
-- Name: item_unit_conversions item_unit_conversions_to_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.item_unit_conversions
    ADD CONSTRAINT item_unit_conversions_to_unit_id_fkey FOREIGN KEY (to_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7643 (class 2606 OID 35842)
-- Name: items items_category_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_category_id_fkey FOREIGN KEY (category_id) REFERENCES inventory.item_categories(category_id);


--
-- TOC entry 7644 (class 2606 OID 35847)
-- Name: items items_stock_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.items
    ADD CONSTRAINT items_stock_unit_id_fkey FOREIGN KEY (stock_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7804 (class 2606 OID 37403)
-- Name: quality_releases quality_releases_stock_movement_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.quality_releases
    ADD CONSTRAINT quality_releases_stock_movement_id_fkey FOREIGN KEY (stock_movement_id) REFERENCES inventory.stock_movements(stock_movement_id);


--
-- TOC entry 7758 (class 2606 OID 36883)
-- Name: reorder_history reorder_history_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7759 (class 2606 OID 36903)
-- Name: reorder_history reorder_history_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7760 (class 2606 OID 36888)
-- Name: reorder_history reorder_history_reorder_setting_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_reorder_setting_id_fkey FOREIGN KEY (reorder_setting_id) REFERENCES inventory.item_reorder_settings(reorder_setting_id);


--
-- TOC entry 7761 (class 2606 OID 36898)
-- Name: reorder_history reorder_history_replenishment_request_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_replenishment_request_id_fkey FOREIGN KEY (replenishment_request_id) REFERENCES inventory.stock_replenishment_requests(replenishment_request_id);


--
-- TOC entry 7762 (class 2606 OID 36893)
-- Name: reorder_history reorder_history_stock_alert_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.reorder_history
    ADD CONSTRAINT reorder_history_stock_alert_id_fkey FOREIGN KEY (stock_alert_id) REFERENCES inventory.stock_alerts(stock_alert_id);


--
-- TOC entry 7686 (class 2606 OID 36271)
-- Name: stock_adjustments stock_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7687 (class 2606 OID 36261)
-- Name: stock_adjustments stock_adjustments_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7688 (class 2606 OID 36251)
-- Name: stock_adjustments stock_adjustments_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7689 (class 2606 OID 36266)
-- Name: stock_adjustments stock_adjustments_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7690 (class 2606 OID 36256)
-- Name: stock_adjustments stock_adjustments_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_adjustments
    ADD CONSTRAINT stock_adjustments_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7698 (class 2606 OID 36365)
-- Name: stock_alerts stock_alerts_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7699 (class 2606 OID 36355)
-- Name: stock_alerts stock_alerts_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7700 (class 2606 OID 36360)
-- Name: stock_alerts stock_alerts_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_alerts
    ADD CONSTRAINT stock_alerts_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7649 (class 2606 OID 35931)
-- Name: stock_balances stock_balances_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7650 (class 2606 OID 35936)
-- Name: stock_balances stock_balances_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_balances
    ADD CONSTRAINT stock_balances_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7666 (class 2606 OID 36082)
-- Name: stock_batches stock_batches_goods_receipt_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_goods_receipt_item_id_fkey FOREIGN KEY (goods_receipt_item_id) REFERENCES inventory.goods_receipt_items(goods_receipt_item_id);


--
-- TOC entry 7667 (class 2606 OID 36077)
-- Name: stock_batches stock_batches_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_batches
    ADD CONSTRAINT stock_batches_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7675 (class 2606 OID 36181)
-- Name: stock_issues stock_issues_issued_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_issued_by_fkey FOREIGN KEY (issued_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7676 (class 2606 OID 36171)
-- Name: stock_issues stock_issues_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7677 (class 2606 OID 36161)
-- Name: stock_issues stock_issues_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7678 (class 2606 OID 36186)
-- Name: stock_issues stock_issues_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7679 (class 2606 OID 36166)
-- Name: stock_issues stock_issues_reservation_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_reservation_id_fkey FOREIGN KEY (reservation_id) REFERENCES inventory.stock_reservations(reservation_id);


--
-- TOC entry 7680 (class 2606 OID 36176)
-- Name: stock_issues stock_issues_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_issues
    ADD CONSTRAINT stock_issues_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7763 (class 2606 OID 36930)
-- Name: stock_movement_approvals stock_movement_approvals_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7764 (class 2606 OID 36920)
-- Name: stock_movement_approvals stock_movement_approvals_stock_movement_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_stock_movement_id_fkey FOREIGN KEY (stock_movement_id) REFERENCES inventory.stock_movements(stock_movement_id);


--
-- TOC entry 7765 (class 2606 OID 36925)
-- Name: stock_movement_approvals stock_movement_approvals_submitted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movement_approvals
    ADD CONSTRAINT stock_movement_approvals_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7652 (class 2606 OID 35960)
-- Name: stock_movements stock_movements_from_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_from_location_id_fkey FOREIGN KEY (from_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7653 (class 2606 OID 35955)
-- Name: stock_movements stock_movements_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7654 (class 2606 OID 35970)
-- Name: stock_movements stock_movements_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7655 (class 2606 OID 35965)
-- Name: stock_movements stock_movements_to_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_movements
    ADD CONSTRAINT stock_movements_to_location_id_fkey FOREIGN KEY (to_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7663 (class 2606 OID 36053)
-- Name: stock_receipt_inspections stock_receipt_inspections_goods_receipt_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_goods_receipt_item_id_fkey FOREIGN KEY (goods_receipt_item_id) REFERENCES inventory.goods_receipt_items(goods_receipt_item_id);


--
-- TOC entry 7664 (class 2606 OID 36058)
-- Name: stock_receipt_inspections stock_receipt_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_receipt_inspections
    ADD CONSTRAINT stock_receipt_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7751 (class 2606 OID 36830)
-- Name: stock_reconciliation_items stock_reconciliation_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7752 (class 2606 OID 36820)
-- Name: stock_reconciliation_items stock_reconciliation_items_reconciliation_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_reconciliation_id_fkey FOREIGN KEY (reconciliation_id) REFERENCES inventory.stock_reconciliations(reconciliation_id);


--
-- TOC entry 7753 (class 2606 OID 36835)
-- Name: stock_reconciliation_items stock_reconciliation_items_resolved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7754 (class 2606 OID 36825)
-- Name: stock_reconciliation_items stock_reconciliation_items_stocktake_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliation_items
    ADD CONSTRAINT stock_reconciliation_items_stocktake_item_id_fkey FOREIGN KEY (stocktake_item_id) REFERENCES inventory.stocktake_items(stocktake_item_id);


--
-- TOC entry 7747 (class 2606 OID 36800)
-- Name: stock_reconciliations stock_reconciliations_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7748 (class 2606 OID 36790)
-- Name: stock_reconciliations stock_reconciliations_prepared_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_prepared_by_fkey FOREIGN KEY (prepared_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7749 (class 2606 OID 36795)
-- Name: stock_reconciliations stock_reconciliations_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7750 (class 2606 OID 36785)
-- Name: stock_reconciliations stock_reconciliations_stocktake_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reconciliations
    ADD CONSTRAINT stock_reconciliations_stocktake_id_fkey FOREIGN KEY (stocktake_id) REFERENCES inventory.stocktakes(stocktake_id);


--
-- TOC entry 7701 (class 2606 OID 36395)
-- Name: stock_replenishment_requests stock_replenishment_requests_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7702 (class 2606 OID 36390)
-- Name: stock_replenishment_requests stock_replenishment_requests_purchase_request_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_purchase_request_id_fkey FOREIGN KEY (purchase_request_id) REFERENCES finance.purchase_requests(purchase_request_id);


--
-- TOC entry 7703 (class 2606 OID 36400)
-- Name: stock_replenishment_requests stock_replenishment_requests_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7704 (class 2606 OID 36385)
-- Name: stock_replenishment_requests stock_replenishment_requests_stock_alert_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_replenishment_requests
    ADD CONSTRAINT stock_replenishment_requests_stock_alert_id_fkey FOREIGN KEY (stock_alert_id) REFERENCES inventory.stock_alerts(stock_alert_id);


--
-- TOC entry 7670 (class 2606 OID 36131)
-- Name: stock_reservations stock_reservations_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7671 (class 2606 OID 36126)
-- Name: stock_reservations stock_reservations_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7672 (class 2606 OID 36121)
-- Name: stock_reservations stock_reservations_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7673 (class 2606 OID 36141)
-- Name: stock_reservations stock_reservations_reserved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_reserved_by_fkey FOREIGN KEY (reserved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7674 (class 2606 OID 36136)
-- Name: stock_reservations stock_reservations_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_reservations
    ADD CONSTRAINT stock_reservations_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7681 (class 2606 OID 36213)
-- Name: stock_returns stock_returns_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7682 (class 2606 OID 36228)
-- Name: stock_returns stock_returns_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7683 (class 2606 OID 36223)
-- Name: stock_returns stock_returns_returned_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_returned_by_fkey FOREIGN KEY (returned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7684 (class 2606 OID 36208)
-- Name: stock_returns stock_returns_stock_issue_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_stock_issue_id_fkey FOREIGN KEY (stock_issue_id) REFERENCES inventory.stock_issues(stock_issue_id);


--
-- TOC entry 7685 (class 2606 OID 36218)
-- Name: stock_returns stock_returns_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_returns
    ADD CONSTRAINT stock_returns_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7766 (class 2606 OID 36950)
-- Name: stock_transfer_history stock_transfer_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7767 (class 2606 OID 36945)
-- Name: stock_transfer_history stock_transfer_history_stock_transfer_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfer_history
    ADD CONSTRAINT stock_transfer_history_stock_transfer_id_fkey FOREIGN KEY (stock_transfer_id) REFERENCES inventory.stock_transfers(stock_transfer_id);


--
-- TOC entry 7718 (class 2606 OID 36541)
-- Name: stock_transfers stock_transfers_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7719 (class 2606 OID 36521)
-- Name: stock_transfers stock_transfers_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7720 (class 2606 OID 36546)
-- Name: stock_transfers stock_transfers_dispatched_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_dispatched_by_fkey FOREIGN KEY (dispatched_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7721 (class 2606 OID 36526)
-- Name: stock_transfers stock_transfers_from_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_from_location_id_fkey FOREIGN KEY (from_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7722 (class 2606 OID 36516)
-- Name: stock_transfers stock_transfers_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7723 (class 2606 OID 36551)
-- Name: stock_transfers stock_transfers_received_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7724 (class 2606 OID 36536)
-- Name: stock_transfers stock_transfers_requested_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7725 (class 2606 OID 36531)
-- Name: stock_transfers stock_transfers_to_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_transfers
    ADD CONSTRAINT stock_transfers_to_location_id_fkey FOREIGN KEY (to_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7705 (class 2606 OID 36446)
-- Name: stock_wastage stock_wastage_approved_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7706 (class 2606 OID 36426)
-- Name: stock_wastage stock_wastage_batch_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_batch_id_fkey FOREIGN KEY (batch_id) REFERENCES inventory.stock_batches(batch_id);


--
-- TOC entry 7707 (class 2606 OID 36421)
-- Name: stock_wastage stock_wastage_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7708 (class 2606 OID 36436)
-- Name: stock_wastage stock_wastage_order_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7709 (class 2606 OID 36441)
-- Name: stock_wastage stock_wastage_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7710 (class 2606 OID 36431)
-- Name: stock_wastage stock_wastage_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7711 (class 2606 OID 36451)
-- Name: stock_wastage stock_wastage_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stock_wastage
    ADD CONSTRAINT stock_wastage_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7694 (class 2606 OID 36335)
-- Name: stocktake_items stocktake_items_counted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_counted_by_fkey FOREIGN KEY (counted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7695 (class 2606 OID 36325)
-- Name: stocktake_items stocktake_items_item_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7696 (class 2606 OID 36320)
-- Name: stocktake_items stocktake_items_stocktake_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_stocktake_id_fkey FOREIGN KEY (stocktake_id) REFERENCES inventory.stocktakes(stocktake_id);


--
-- TOC entry 7697 (class 2606 OID 36330)
-- Name: stocktake_items stocktake_items_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktake_items
    ADD CONSTRAINT stocktake_items_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7691 (class 2606 OID 36296)
-- Name: stocktakes stocktakes_conducted_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_conducted_by_fkey FOREIGN KEY (conducted_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7692 (class 2606 OID 36301)
-- Name: stocktakes stocktakes_verified_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7693 (class 2606 OID 36291)
-- Name: stocktakes stocktakes_warehouse_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.stocktakes
    ADD CONSTRAINT stocktakes_warehouse_id_fkey FOREIGN KEY (warehouse_id) REFERENCES inventory.warehouses(warehouse_id);


--
-- TOC entry 7648 (class 2606 OID 35913)
-- Name: storage_locations storage_locations_warehouse_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.storage_locations
    ADD CONSTRAINT storage_locations_warehouse_id_fkey FOREIGN KEY (warehouse_id) REFERENCES inventory.warehouses(warehouse_id);


--
-- TOC entry 7726 (class 2606 OID 36585)
-- Name: temperature_logs temperature_logs_action_taken_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_action_taken_by_fkey FOREIGN KEY (action_taken_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7727 (class 2606 OID 36575)
-- Name: temperature_logs temperature_logs_recorded_by_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7728 (class 2606 OID 36580)
-- Name: temperature_logs temperature_logs_reported_to_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_reported_to_fkey FOREIGN KEY (reported_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7729 (class 2606 OID 36570)
-- Name: temperature_logs temperature_logs_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.temperature_logs
    ADD CONSTRAINT temperature_logs_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7641 (class 2606 OID 35814)
-- Name: unit_conversions unit_conversions_from_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_from_unit_id_fkey FOREIGN KEY (from_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7642 (class 2606 OID 35819)
-- Name: unit_conversions unit_conversions_to_unit_id_fkey; Type: FK CONSTRAINT; Schema: inventory; Owner: postgres
--

ALTER TABLE ONLY inventory.unit_conversions
    ADD CONSTRAINT unit_conversions_to_unit_id_fkey FOREIGN KEY (to_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7785 (class 2606 OID 37118)
-- Name: equipment_maintenance equipment_maintenance_equipment_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_equipment_id_fkey FOREIGN KEY (equipment_id) REFERENCES production.equipment(equipment_id);


--
-- TOC entry 7786 (class 2606 OID 37123)
-- Name: equipment_maintenance equipment_maintenance_recorded_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment_maintenance
    ADD CONSTRAINT equipment_maintenance_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7784 (class 2606 OID 37101)
-- Name: equipment equipment_storage_location_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.equipment
    ADD CONSTRAINT equipment_storage_location_id_fkey FOREIGN KEY (storage_location_id) REFERENCES inventory.storage_locations(storage_location_id);


--
-- TOC entry 7791 (class 2606 OID 37249)
-- Name: production_batches fk_batch_finished_item; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_finished_item FOREIGN KEY (finished_item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7792 (class 2606 OID 37259)
-- Name: production_batches fk_batch_output_unit; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_output_unit FOREIGN KEY (output_unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7793 (class 2606 OID 37244)
-- Name: production_batches fk_batch_production_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_production_order FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7794 (class 2606 OID 37254)
-- Name: production_batches fk_batch_recipe; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_recipe FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7795 (class 2606 OID 37264)
-- Name: production_batches fk_batch_supervisor; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_batches
    ADD CONSTRAINT fk_batch_supervisor FOREIGN KEY (production_supervisor_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7774 (class 2606 OID 37274)
-- Name: ingredient_usage fk_ingredient_usage_batch; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT fk_ingredient_usage_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7775 (class 2606 OID 37282)
-- Name: ingredient_usage fk_ingredient_usage_batch_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT fk_ingredient_usage_batch_order FOREIGN KEY (production_batch_id, production_order_id) REFERENCES production.production_batches(production_batch_id, production_order_id);


--
-- TOC entry 7780 (class 2606 OID 37307)
-- Name: quality_inspections fk_quality_inspection_batch_order; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT fk_quality_inspection_batch_order FOREIGN KEY (production_batch_id, production_order_id) REFERENCES production.production_batches(production_batch_id, production_order_id);


--
-- TOC entry 7781 (class 2606 OID 37299)
-- Name: quality_inspections fk_quality_inspections_production_batch; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT fk_quality_inspections_production_batch FOREIGN KEY (production_batch_id) REFERENCES production.production_batches(production_batch_id);


--
-- TOC entry 7776 (class 2606 OID 37044)
-- Name: ingredient_usage ingredient_usage_item_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7777 (class 2606 OID 37039)
-- Name: ingredient_usage ingredient_usage_production_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_production_order_id_fkey FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7778 (class 2606 OID 37054)
-- Name: ingredient_usage ingredient_usage_recorded_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7779 (class 2606 OID 37049)
-- Name: ingredient_usage ingredient_usage_unit_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.ingredient_usage
    ADD CONSTRAINT ingredient_usage_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7772 (class 2606 OID 37019)
-- Name: production_orders production_orders_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7773 (class 2606 OID 37024)
-- Name: production_orders production_orders_recipe_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.production_orders
    ADD CONSTRAINT production_orders_recipe_id_fkey FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7782 (class 2606 OID 37085)
-- Name: quality_inspections quality_inspections_inspected_by_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_inspected_by_fkey FOREIGN KEY (inspected_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7783 (class 2606 OID 37080)
-- Name: quality_inspections quality_inspections_production_order_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.quality_inspections
    ADD CONSTRAINT quality_inspections_production_order_id_fkey FOREIGN KEY (production_order_id) REFERENCES production.production_orders(production_order_id);


--
-- TOC entry 7769 (class 2606 OID 36998)
-- Name: recipe_ingredients recipe_ingredients_item_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_item_id_fkey FOREIGN KEY (item_id) REFERENCES inventory.items(item_id);


--
-- TOC entry 7770 (class 2606 OID 36993)
-- Name: recipe_ingredients recipe_ingredients_recipe_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_recipe_id_fkey FOREIGN KEY (recipe_id) REFERENCES production.recipes(recipe_id);


--
-- TOC entry 7771 (class 2606 OID 37003)
-- Name: recipe_ingredients recipe_ingredients_unit_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipe_ingredients
    ADD CONSTRAINT recipe_ingredients_unit_id_fkey FOREIGN KEY (unit_id) REFERENCES inventory.units_of_measure(unit_id);


--
-- TOC entry 7768 (class 2606 OID 36979)
-- Name: recipes recipes_meal_id_fkey; Type: FK CONSTRAINT; Schema: production; Owner: postgres
--

ALTER TABLE ONLY production.recipes
    ADD CONSTRAINT recipes_meal_id_fkey FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7365 (class 2606 OID 33009)
-- Name: customer_addresses customer_addresses_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7366 (class 2606 OID 33004)
-- Name: customer_addresses customer_addresses_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_addresses
    ADD CONSTRAINT customer_addresses_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7396 (class 2606 OID 33333)
-- Name: customer_communications customer_communications_communicated_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_communicated_by_fkey FOREIGN KEY (communicated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7397 (class 2606 OID 33323)
-- Name: customer_communications customer_communications_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7398 (class 2606 OID 33328)
-- Name: customer_communications customer_communications_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_communications
    ADD CONSTRAINT customer_communications_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7389 (class 2606 OID 33278)
-- Name: customer_complaints customer_complaints_assigned_to_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7390 (class 2606 OID 33268)
-- Name: customer_complaints customer_complaints_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7391 (class 2606 OID 33263)
-- Name: customer_complaints customer_complaints_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7392 (class 2606 OID 33273)
-- Name: customer_complaints customer_complaints_received_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_complaints
    ADD CONSTRAINT customer_complaints_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7363 (class 2606 OID 32985)
-- Name: customer_contacts customer_contacts_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7364 (class 2606 OID 32980)
-- Name: customer_contacts customer_contacts_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_contacts
    ADD CONSTRAINT customer_contacts_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7393 (class 2606 OID 33294)
-- Name: customer_feedback customer_feedback_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7394 (class 2606 OID 33299)
-- Name: customer_feedback customer_feedback_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7395 (class 2606 OID 33304)
-- Name: customer_feedback customer_feedback_received_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_feedback
    ADD CONSTRAINT customer_feedback_received_by_fkey FOREIGN KEY (received_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7399 (class 2606 OID 33365)
-- Name: customer_follow_ups customer_follow_ups_assigned_to_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES core.employees(employee_id);


--
-- TOC entry 7400 (class 2606 OID 33360)
-- Name: customer_follow_ups customer_follow_ups_communication_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_communication_id_fkey FOREIGN KEY (communication_id) REFERENCES sales.customer_communications(communication_id);


--
-- TOC entry 7401 (class 2606 OID 33350)
-- Name: customer_follow_ups customer_follow_ups_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7402 (class 2606 OID 33355)
-- Name: customer_follow_ups customer_follow_ups_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_follow_ups
    ADD CONSTRAINT customer_follow_ups_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7367 (class 2606 OID 33042)
-- Name: customer_orders customer_orders_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7368 (class 2606 OID 33032)
-- Name: customer_orders customer_orders_customer_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES sales.customers(customer_id);


--
-- TOC entry 7369 (class 2606 OID 33037)
-- Name: customer_orders customer_orders_delivery_address_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customer_orders
    ADD CONSTRAINT customer_orders_delivery_address_id_fkey FOREIGN KEY (delivery_address_id) REFERENCES sales.customer_addresses(address_id);


--
-- TOC entry 7361 (class 2606 OID 32958)
-- Name: customers customers_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7362 (class 2606 OID 32963)
-- Name: customers customers_updated_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.customers
    ADD CONSTRAINT customers_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7411 (class 2606 OID 33455)
-- Name: delivery_attempts delivery_attempts_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7412 (class 2606 OID 33460)
-- Name: delivery_attempts delivery_attempts_handled_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_attempts
    ADD CONSTRAINT delivery_attempts_handled_by_fkey FOREIGN KEY (handled_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7417 (class 2606 OID 33507)
-- Name: delivery_confirmations delivery_confirmations_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7418 (class 2606 OID 33512)
-- Name: delivery_confirmations delivery_confirmations_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_confirmations
    ADD CONSTRAINT delivery_confirmations_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7419 (class 2606 OID 33530)
-- Name: delivery_expenses delivery_expenses_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7420 (class 2606 OID 33535)
-- Name: delivery_expenses delivery_expenses_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_expenses
    ADD CONSTRAINT delivery_expenses_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7421 (class 2606 OID 33553)
-- Name: delivery_packaging delivery_packaging_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7422 (class 2606 OID 33558)
-- Name: delivery_packaging delivery_packaging_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_packaging
    ADD CONSTRAINT delivery_packaging_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7423 (class 2606 OID 33578)
-- Name: delivery_status_history delivery_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7424 (class 2606 OID 33573)
-- Name: delivery_status_history delivery_status_history_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.delivery_status_history
    ADD CONSTRAINT delivery_status_history_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7403 (class 2606 OID 38233)
-- Name: order_audit_log fk_order_audit_modification; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT fk_order_audit_modification FOREIGN KEY (modification_id) REFERENCES sales.order_modification_requests(modification_id);


--
-- TOC entry 7370 (class 2606 OID 37222)
-- Name: order_items fk_order_item_meal_mapping; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT fk_order_item_meal_mapping FOREIGN KEY (mapping_id, meal_id) REFERENCES inventory.meal_inventory_mappings(mapping_id, meal_id);


--
-- TOC entry 7371 (class 2606 OID 38239)
-- Name: order_items fk_order_items_modification; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT fk_order_items_modification FOREIGN KEY (modification_id) REFERENCES sales.order_modification_requests(modification_id);


--
-- TOC entry 7434 (class 2606 OID 33690)
-- Name: order_approvals order_approvals_approver_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_approver_id_fkey FOREIGN KEY (approver_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7435 (class 2606 OID 33680)
-- Name: order_approvals order_approvals_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7436 (class 2606 OID 33685)
-- Name: order_approvals order_approvals_requested_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_approvals
    ADD CONSTRAINT order_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7430 (class 2606 OID 33662)
-- Name: order_assignments order_assignments_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7431 (class 2606 OID 33657)
-- Name: order_assignments order_assignments_assigned_employee_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_assigned_employee_id_fkey FOREIGN KEY (assigned_employee_id) REFERENCES core.employees(employee_id);


--
-- TOC entry 7432 (class 2606 OID 33652)
-- Name: order_assignments order_assignments_department_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_department_id_fkey FOREIGN KEY (department_id) REFERENCES core.departments(department_id);


--
-- TOC entry 7433 (class 2606 OID 33647)
-- Name: order_assignments order_assignments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_assignments
    ADD CONSTRAINT order_assignments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7404 (class 2606 OID 33386)
-- Name: order_audit_log order_audit_log_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7405 (class 2606 OID 33381)
-- Name: order_audit_log order_audit_log_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_audit_log
    ADD CONSTRAINT order_audit_log_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7382 (class 2606 OID 33199)
-- Name: order_cancellations order_cancellations_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7383 (class 2606 OID 33189)
-- Name: order_cancellations order_cancellations_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7384 (class 2606 OID 33194)
-- Name: order_cancellations order_cancellations_requested_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_cancellations
    ADD CONSTRAINT order_cancellations_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7385 (class 2606 OID 33223)
-- Name: order_confirmations order_confirmations_confirmed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_confirmed_by_fkey FOREIGN KEY (confirmed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7386 (class 2606 OID 33218)
-- Name: order_confirmations order_confirmations_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_confirmations
    ADD CONSTRAINT order_confirmations_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7408 (class 2606 OID 33437)
-- Name: order_deliveries order_deliveries_authorised_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_authorised_by_fkey FOREIGN KEY (authorised_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7409 (class 2606 OID 33427)
-- Name: order_deliveries order_deliveries_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7410 (class 2606 OID 33432)
-- Name: order_deliveries order_deliveries_verified_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_deliveries
    ADD CONSTRAINT order_deliveries_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7376 (class 2606 OID 33120)
-- Name: order_delivery_addresses order_delivery_addresses_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_delivery_addresses
    ADD CONSTRAINT order_delivery_addresses_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7406 (class 2606 OID 33404)
-- Name: order_documents order_documents_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_documents
    ADD CONSTRAINT order_documents_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7407 (class 2606 OID 33409)
-- Name: order_documents order_documents_uploaded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_documents
    ADD CONSTRAINT order_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7425 (class 2606 OID 33600)
-- Name: order_internal_notes order_internal_notes_created_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_internal_notes
    ADD CONSTRAINT order_internal_notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7426 (class 2606 OID 33595)
-- Name: order_internal_notes order_internal_notes_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_internal_notes
    ADD CONSTRAINT order_internal_notes_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7374 (class 2606 OID 33102)
-- Name: order_item_customisations order_item_customisations_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_item_customisations
    ADD CONSTRAINT order_item_customisations_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7375 (class 2606 OID 33097)
-- Name: order_item_customisations order_item_customisations_order_item_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_item_customisations
    ADD CONSTRAINT order_item_customisations_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES sales.order_items(order_item_id);


--
-- TOC entry 7372 (class 2606 OID 33078)
-- Name: order_items order_items_meal_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT order_items_meal_id_fkey FOREIGN KEY (meal_id) REFERENCES sales.meals(meal_id);


--
-- TOC entry 7373 (class 2606 OID 33073)
-- Name: order_items order_items_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7379 (class 2606 OID 33160)
-- Name: order_modification_requests order_modification_requests_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7380 (class 2606 OID 33165)
-- Name: order_modification_requests order_modification_requests_requested_by_employee_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_requested_by_employee_fkey FOREIGN KEY (requested_by_employee) REFERENCES core.employees(employee_id);


--
-- TOC entry 7381 (class 2606 OID 33170)
-- Name: order_modification_requests order_modification_requests_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_modification_requests
    ADD CONSTRAINT order_modification_requests_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7387 (class 2606 OID 33245)
-- Name: order_price_adjustments order_price_adjustments_approved_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_price_adjustments
    ADD CONSTRAINT order_price_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7388 (class 2606 OID 33240)
-- Name: order_price_adjustments order_price_adjustments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_price_adjustments
    ADD CONSTRAINT order_price_adjustments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7427 (class 2606 OID 33625)
-- Name: order_priorities order_priorities_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7428 (class 2606 OID 33620)
-- Name: order_priorities order_priorities_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7429 (class 2606 OID 33630)
-- Name: order_priorities order_priorities_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_priorities
    ADD CONSTRAINT order_priorities_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7440 (class 2606 OID 33743)
-- Name: order_sources order_sources_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7441 (class 2606 OID 33748)
-- Name: order_sources order_sources_recorded_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_sources
    ADD CONSTRAINT order_sources_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7377 (class 2606 OID 33140)
-- Name: order_status_history order_status_history_changed_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_status_history
    ADD CONSTRAINT order_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7378 (class 2606 OID 33135)
-- Name: order_status_history order_status_history_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_status_history
    ADD CONSTRAINT order_status_history_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7437 (class 2606 OID 33728)
-- Name: order_tag_assignments order_tag_assignments_assigned_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7438 (class 2606 OID 33718)
-- Name: order_tag_assignments order_tag_assignments_order_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_order_id_fkey FOREIGN KEY (order_id) REFERENCES sales.customer_orders(order_id);


--
-- TOC entry 7439 (class 2606 OID 33723)
-- Name: order_tag_assignments order_tag_assignments_tag_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.order_tag_assignments
    ADD CONSTRAINT order_tag_assignments_tag_id_fkey FOREIGN KEY (tag_id) REFERENCES sales.order_tags(tag_id);


--
-- TOC entry 7413 (class 2606 OID 33492)
-- Name: returned_meal_inspections returned_meal_inspections_decision_by_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_decision_by_fkey FOREIGN KEY (decision_by) REFERENCES core.employees(employee_id);


--
-- TOC entry 7414 (class 2606 OID 33477)
-- Name: returned_meal_inspections returned_meal_inspections_delivery_id_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_delivery_id_fkey FOREIGN KEY (delivery_id) REFERENCES sales.order_deliveries(delivery_id);


--
-- TOC entry 7415 (class 2606 OID 33482)
-- Name: returned_meal_inspections returned_meal_inspections_inspected_by_qc_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_inspected_by_qc_fkey FOREIGN KEY (inspected_by_qc) REFERENCES core.employees(employee_id);


--
-- TOC entry 7416 (class 2606 OID 33487)
-- Name: returned_meal_inspections returned_meal_inspections_inspected_by_storekeeper_fkey; Type: FK CONSTRAINT; Schema: sales; Owner: postgres
--

ALTER TABLE ONLY sales.returned_meal_inspections
    ADD CONSTRAINT returned_meal_inspections_inspected_by_storekeeper_fkey FOREIGN KEY (inspected_by_storekeeper) REFERENCES core.employees(employee_id);


--
-- TOC entry 8466 (class 0 OID 0)
-- Dependencies: 6
-- Name: SCHEMA core; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA core TO freesia_app;


--
-- TOC entry 8467 (class 0 OID 0)
-- Dependencies: 8
-- Name: SCHEMA finance; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA finance TO freesia_app;


--
-- TOC entry 8468 (class 0 OID 0)
-- Dependencies: 11
-- Name: SCHEMA hr; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA hr TO freesia_app;


--
-- TOC entry 8469 (class 0 OID 0)
-- Dependencies: 9
-- Name: SCHEMA inventory; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA inventory TO freesia_app;


--
-- TOC entry 8470 (class 0 OID 0)
-- Dependencies: 10
-- Name: SCHEMA production; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA production TO freesia_app;


--
-- TOC entry 8471 (class 0 OID 0)
-- Dependencies: 7
-- Name: SCHEMA sales; Type: ACL; Schema: -; Owner: postgres
--

GRANT USAGE ON SCHEMA sales TO freesia_app;


--
-- TOC entry 8472 (class 0 OID 0)
-- Dependencies: 706
-- Name: FUNCTION log_customer_payment_status_change(); Type: ACL; Schema: finance; Owner: postgres
--

REVOKE ALL ON FUNCTION finance.log_customer_payment_status_change() FROM PUBLIC;


--
-- TOC entry 8473 (class 0 OID 0)
-- Dependencies: 708
-- Name: FUNCTION reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text); Type: ACL; Schema: finance; Owner: postgres
--

REVOKE ALL ON FUNCTION finance.reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION finance.reverse_customer_payment(p_payment_id integer, p_reversed_by integer, p_reversal_reason text) TO freesia_app;


--
-- TOC entry 8474 (class 0 OID 0)
-- Dependencies: 707
-- Name: FUNCTION verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text); Type: ACL; Schema: finance; Owner: postgres
--

REVOKE ALL ON FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text) FROM PUBLIC;
GRANT ALL ON FUNCTION finance.verify_customer_payment(p_payment_id integer, p_verified_by integer, p_verification_note text) TO freesia_app;


--
-- TOC entry 8475 (class 0 OID 0)
-- Dependencies: 716
-- Name: FUNCTION apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb); Type: ACL; Schema: sales; Owner: postgres
--

REVOKE ALL ON FUNCTION sales.apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION sales.apply_order_item_modification(p_modification_id integer, p_order_item_id integer, p_changed_by integer, p_change_reason text, p_changes jsonb) TO freesia_app;


--
-- TOC entry 8476 (class 0 OID 0)
-- Dependencies: 715
-- Name: FUNCTION log_delivery_status_change(); Type: ACL; Schema: sales; Owner: postgres
--

REVOKE ALL ON FUNCTION sales.log_delivery_status_change() FROM PUBLIC;


--
-- TOC entry 8477 (class 0 OID 0)
-- Dependencies: 224
-- Name: TABLE departments; Type: ACL; Schema: core; Owner: postgres
--

GRANT SELECT ON TABLE core.departments TO freesia_app;


--
-- TOC entry 8478 (class 0 OID 0)
-- Dependencies: 228
-- Name: TABLE employees; Type: ACL; Schema: core; Owner: postgres
--

GRANT SELECT ON TABLE core.employees TO freesia_app;


--
-- TOC entry 8479 (class 0 OID 0)
-- Dependencies: 226
-- Name: TABLE organizational_units; Type: ACL; Schema: core; Owner: postgres
--

GRANT SELECT ON TABLE core.organizational_units TO freesia_app;


--
-- TOC entry 8480 (class 0 OID 0)
-- Dependencies: 534
-- Name: TABLE system_roles; Type: ACL; Schema: core; Owner: postgres
--

GRANT SELECT ON TABLE core.system_roles TO freesia_app;


--
-- TOC entry 8481 (class 0 OID 0)
-- Dependencies: 536
-- Name: TABLE user_accounts; Type: ACL; Schema: core; Owner: postgres
--

GRANT SELECT ON TABLE core.user_accounts TO freesia_app;


--
-- TOC entry 8482 (class 0 OID 0)
-- Dependencies: 612
-- Name: TABLE approval_authorities; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.approval_authorities TO freesia_app;


--
-- TOC entry 8484 (class 0 OID 0)
-- Dependencies: 362
-- Name: TABLE bank_reconciliation_adjustments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_reconciliation_adjustments TO freesia_app;


--
-- TOC entry 8485 (class 0 OID 0)
-- Dependencies: 575
-- Name: TABLE bank_reconciliation_exceptions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_reconciliation_exceptions TO freesia_app;


--
-- TOC entry 8487 (class 0 OID 0)
-- Dependencies: 594
-- Name: TABLE bank_reconciliation_match_history; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_reconciliation_match_history TO freesia_app;


--
-- TOC entry 8489 (class 0 OID 0)
-- Dependencies: 578
-- Name: TABLE bank_reconciliation_matches; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_reconciliation_matches TO freesia_app;


--
-- TOC entry 8491 (class 0 OID 0)
-- Dependencies: 360
-- Name: TABLE bank_reconciliations; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_reconciliations TO freesia_app;


--
-- TOC entry 8492 (class 0 OID 0)
-- Dependencies: 588
-- Name: TABLE bank_statement_closure_cycles; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statement_closure_cycles TO freesia_app;


--
-- TOC entry 8494 (class 0 OID 0)
-- Dependencies: 582
-- Name: TABLE bank_statement_closures; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statement_closures TO freesia_app;


--
-- TOC entry 8496 (class 0 OID 0)
-- Dependencies: 358
-- Name: TABLE bank_statement_lines; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statement_lines TO freesia_app;


--
-- TOC entry 8497 (class 0 OID 0)
-- Dependencies: 584
-- Name: TABLE bank_statement_reopenings; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statement_reopenings TO freesia_app;


--
-- TOC entry 8499 (class 0 OID 0)
-- Dependencies: 571
-- Name: TABLE bank_statement_transactions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statement_transactions TO freesia_app;


--
-- TOC entry 8501 (class 0 OID 0)
-- Dependencies: 356
-- Name: TABLE bank_statements; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_statements TO freesia_app;


--
-- TOC entry 8502 (class 0 OID 0)
-- Dependencies: 586
-- Name: TABLE bank_transaction_corrections; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_transaction_corrections TO freesia_app;


--
-- TOC entry 8504 (class 0 OID 0)
-- Dependencies: 318
-- Name: TABLE bank_transactions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.bank_transactions TO freesia_app;


--
-- TOC entry 8505 (class 0 OID 0)
-- Dependencies: 324
-- Name: TABLE cash_deposits; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.cash_deposits TO freesia_app;


--
-- TOC entry 8506 (class 0 OID 0)
-- Dependencies: 322
-- Name: TABLE cash_reconciliation_adjustments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.cash_reconciliation_adjustments TO freesia_app;


--
-- TOC entry 8507 (class 0 OID 0)
-- Dependencies: 320
-- Name: TABLE cash_reconciliations; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.cash_reconciliations TO freesia_app;


--
-- TOC entry 8508 (class 0 OID 0)
-- Dependencies: 346
-- Name: TABLE chart_of_accounts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.chart_of_accounts TO freesia_app;


--
-- TOC entry 8509 (class 0 OID 0)
-- Dependencies: 316
-- Name: TABLE company_bank_accounts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.company_bank_accounts TO freesia_app;


--
-- TOC entry 8510 (class 0 OID 0)
-- Dependencies: 342
-- Name: TABLE currencies; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.currencies TO freesia_app;


--
-- TOC entry 8511 (class 0 OID 0)
-- Dependencies: 314
-- Name: TABLE customer_account_statements; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.customer_account_statements TO freesia_app;


--
-- TOC entry 8512 (class 0 OID 0)
-- Dependencies: 304
-- Name: TABLE customer_invoices; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.customer_invoices TO freesia_app;


--
-- TOC entry 8513 (class 0 OID 0)
-- Dependencies: 312
-- Name: TABLE customer_payment_receipts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.customer_payment_receipts TO freesia_app;


--
-- TOC entry 8515 (class 0 OID 0)
-- Dependencies: 306
-- Name: TABLE customer_payments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.customer_payments TO freesia_app;


--
-- TOC entry 8516 (class 0 OID 0)
-- Dependencies: 310
-- Name: TABLE customer_refunds; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.customer_refunds TO freesia_app;


--
-- TOC entry 8517 (class 0 OID 0)
-- Dependencies: 344
-- Name: TABLE exchange_rates; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.exchange_rates TO freesia_app;


--
-- TOC entry 8518 (class 0 OID 0)
-- Dependencies: 330
-- Name: TABLE expense_documents; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.expense_documents TO freesia_app;


--
-- TOC entry 8519 (class 0 OID 0)
-- Dependencies: 328
-- Name: TABLE expense_payments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.expense_payments TO freesia_app;


--
-- TOC entry 8520 (class 0 OID 0)
-- Dependencies: 326
-- Name: TABLE expense_requests; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.expense_requests TO freesia_app;


--
-- TOC entry 8521 (class 0 OID 0)
-- Dependencies: 610
-- Name: TABLE financial_period_approvals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_approvals TO freesia_app;


--
-- TOC entry 8523 (class 0 OID 0)
-- Dependencies: 601
-- Name: TABLE financial_period_closures; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_closures TO freesia_app;


--
-- TOC entry 8525 (class 0 OID 0)
-- Dependencies: 605
-- Name: TABLE financial_period_control_templates; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_control_templates TO freesia_app;


--
-- TOC entry 8527 (class 0 OID 0)
-- Dependencies: 618
-- Name: TABLE financial_period_follow_up_history; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_follow_up_history TO freesia_app;


--
-- TOC entry 8529 (class 0 OID 0)
-- Dependencies: 614
-- Name: TABLE financial_period_follow_ups; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_follow_ups TO freesia_app;


--
-- TOC entry 8531 (class 0 OID 0)
-- Dependencies: 603
-- Name: TABLE financial_period_reconciliation_checklist; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_period_reconciliation_checklist TO freesia_app;


--
-- TOC entry 8533 (class 0 OID 0)
-- Dependencies: 348
-- Name: TABLE financial_periods; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.financial_periods TO freesia_app;


--
-- TOC entry 8534 (class 0 OID 0)
-- Dependencies: 388
-- Name: TABLE goods_received_note_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.goods_received_note_items TO freesia_app;


--
-- TOC entry 8535 (class 0 OID 0)
-- Dependencies: 386
-- Name: TABLE goods_received_notes; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.goods_received_notes TO freesia_app;


--
-- TOC entry 8536 (class 0 OID 0)
-- Dependencies: 350
-- Name: TABLE journal_entries; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.journal_entries TO freesia_app;


--
-- TOC entry 8537 (class 0 OID 0)
-- Dependencies: 352
-- Name: TABLE journal_entry_lines; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.journal_entry_lines TO freesia_app;


--
-- TOC entry 8538 (class 0 OID 0)
-- Dependencies: 354
-- Name: TABLE journal_reversals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.journal_reversals TO freesia_app;


--
-- TOC entry 8539 (class 0 OID 0)
-- Dependencies: 308
-- Name: TABLE payment_evidence; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.payment_evidence TO freesia_app;


--
-- TOC entry 8540 (class 0 OID 0)
-- Dependencies: 338
-- Name: TABLE petty_cash_claim_documents; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.petty_cash_claim_documents TO freesia_app;


--
-- TOC entry 8541 (class 0 OID 0)
-- Dependencies: 336
-- Name: TABLE petty_cash_expense_claims; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.petty_cash_expense_claims TO freesia_app;


--
-- TOC entry 8542 (class 0 OID 0)
-- Dependencies: 332
-- Name: TABLE petty_cash_funds; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.petty_cash_funds TO freesia_app;


--
-- TOC entry 8543 (class 0 OID 0)
-- Dependencies: 340
-- Name: TABLE petty_cash_replenishments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.petty_cash_replenishments TO freesia_app;


--
-- TOC entry 8544 (class 0 OID 0)
-- Dependencies: 334
-- Name: TABLE petty_cash_transactions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.petty_cash_transactions TO freesia_app;


--
-- TOC entry 8545 (class 0 OID 0)
-- Dependencies: 384
-- Name: TABLE purchase_order_approvals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.purchase_order_approvals TO freesia_app;


--
-- TOC entry 8546 (class 0 OID 0)
-- Dependencies: 382
-- Name: TABLE purchase_order_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.purchase_order_items TO freesia_app;


--
-- TOC entry 8547 (class 0 OID 0)
-- Dependencies: 380
-- Name: TABLE purchase_orders; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.purchase_orders TO freesia_app;


--
-- TOC entry 8548 (class 0 OID 0)
-- Dependencies: 372
-- Name: TABLE purchase_request_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.purchase_request_items TO freesia_app;


--
-- TOC entry 8549 (class 0 OID 0)
-- Dependencies: 370
-- Name: TABLE purchase_requests; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.purchase_requests TO freesia_app;


--
-- TOC entry 8550 (class 0 OID 0)
-- Dependencies: 410
-- Name: TABLE supplier_account_reconciliations; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_account_reconciliations TO freesia_app;


--
-- TOC entry 8551 (class 0 OID 0)
-- Dependencies: 408
-- Name: TABLE supplier_account_transactions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_account_transactions TO freesia_app;


--
-- TOC entry 8552 (class 0 OID 0)
-- Dependencies: 434
-- Name: TABLE supplier_branch_contacts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_branch_contacts TO freesia_app;


--
-- TOC entry 8553 (class 0 OID 0)
-- Dependencies: 432
-- Name: TABLE supplier_branches; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_branches TO freesia_app;


--
-- TOC entry 8554 (class 0 OID 0)
-- Dependencies: 426
-- Name: TABLE supplier_communications; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_communications TO freesia_app;


--
-- TOC entry 8555 (class 0 OID 0)
-- Dependencies: 366
-- Name: TABLE supplier_contacts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_contacts TO freesia_app;


--
-- TOC entry 8556 (class 0 OID 0)
-- Dependencies: 420
-- Name: TABLE supplier_contract_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_contract_items TO freesia_app;


--
-- TOC entry 8557 (class 0 OID 0)
-- Dependencies: 422
-- Name: TABLE supplier_contract_renewals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_contract_renewals TO freesia_app;


--
-- TOC entry 8558 (class 0 OID 0)
-- Dependencies: 418
-- Name: TABLE supplier_contracts; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_contracts TO freesia_app;


--
-- TOC entry 8559 (class 0 OID 0)
-- Dependencies: 416
-- Name: TABLE supplier_corrective_actions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_corrective_actions TO freesia_app;


--
-- TOC entry 8560 (class 0 OID 0)
-- Dependencies: 406
-- Name: TABLE supplier_credit_note_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_credit_note_items TO freesia_app;


--
-- TOC entry 8561 (class 0 OID 0)
-- Dependencies: 404
-- Name: TABLE supplier_credit_notes; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_credit_notes TO freesia_app;


--
-- TOC entry 8562 (class 0 OID 0)
-- Dependencies: 390
-- Name: TABLE supplier_delivery_inspections; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_delivery_inspections TO freesia_app;


--
-- TOC entry 8563 (class 0 OID 0)
-- Dependencies: 436
-- Name: TABLE supplier_delivery_schedules; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_delivery_schedules TO freesia_app;


--
-- TOC entry 8564 (class 0 OID 0)
-- Dependencies: 392
-- Name: TABLE supplier_delivery_shortages; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_delivery_shortages TO freesia_app;


--
-- TOC entry 8565 (class 0 OID 0)
-- Dependencies: 424
-- Name: TABLE supplier_documents; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_documents TO freesia_app;


--
-- TOC entry 8566 (class 0 OID 0)
-- Dependencies: 368
-- Name: TABLE supplier_evaluations; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_evaluations TO freesia_app;


--
-- TOC entry 8567 (class 0 OID 0)
-- Dependencies: 396
-- Name: TABLE supplier_invoice_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_invoice_items TO freesia_app;


--
-- TOC entry 8568 (class 0 OID 0)
-- Dependencies: 394
-- Name: TABLE supplier_invoices; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_invoices TO freesia_app;


--
-- TOC entry 8569 (class 0 OID 0)
-- Dependencies: 400
-- Name: TABLE supplier_payment_approvals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_payment_approvals TO freesia_app;


--
-- TOC entry 8570 (class 0 OID 0)
-- Dependencies: 402
-- Name: TABLE supplier_payment_evidence; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_payment_evidence TO freesia_app;


--
-- TOC entry 8571 (class 0 OID 0)
-- Dependencies: 569
-- Name: TABLE supplier_payment_reversal_approvals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_payment_reversal_approvals TO freesia_app;


--
-- TOC entry 8573 (class 0 OID 0)
-- Dependencies: 567
-- Name: TABLE supplier_payment_reversals; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_payment_reversals TO freesia_app;


--
-- TOC entry 8575 (class 0 OID 0)
-- Dependencies: 398
-- Name: TABLE supplier_payments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_payments TO freesia_app;


--
-- TOC entry 8576 (class 0 OID 0)
-- Dependencies: 414
-- Name: TABLE supplier_performance_reviews; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_performance_reviews TO freesia_app;


--
-- TOC entry 8577 (class 0 OID 0)
-- Dependencies: 376
-- Name: TABLE supplier_quotation_items; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_quotation_items TO freesia_app;


--
-- TOC entry 8578 (class 0 OID 0)
-- Dependencies: 374
-- Name: TABLE supplier_quotations; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_quotations TO freesia_app;


--
-- TOC entry 8579 (class 0 OID 0)
-- Dependencies: 412
-- Name: TABLE supplier_reconciliation_discrepancies; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_reconciliation_discrepancies TO freesia_app;


--
-- TOC entry 8580 (class 0 OID 0)
-- Dependencies: 430
-- Name: TABLE supplier_restrictions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_restrictions TO freesia_app;


--
-- TOC entry 8581 (class 0 OID 0)
-- Dependencies: 428
-- Name: TABLE supplier_risk_assessments; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_risk_assessments TO freesia_app;


--
-- TOC entry 8582 (class 0 OID 0)
-- Dependencies: 378
-- Name: TABLE supplier_selections; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.supplier_selections TO freesia_app;


--
-- TOC entry 8583 (class 0 OID 0)
-- Dependencies: 364
-- Name: TABLE suppliers; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.suppliers TO freesia_app;


--
-- TOC entry 8584 (class 0 OID 0)
-- Dependencies: 558
-- Name: TABLE vw_accounts_payable_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_accounts_payable_dashboard TO freesia_app;


--
-- TOC entry 8585 (class 0 OID 0)
-- Dependencies: 561
-- Name: TABLE vw_accounts_payable_aging; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_accounts_payable_aging TO freesia_app;


--
-- TOC entry 8586 (class 0 OID 0)
-- Dependencies: 562
-- Name: TABLE vw_accounts_payable_aging_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_accounts_payable_aging_summary TO freesia_app;


--
-- TOC entry 8587 (class 0 OID 0)
-- Dependencies: 559
-- Name: TABLE vw_accounts_payable_management_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_accounts_payable_management_summary TO freesia_app;


--
-- TOC entry 8588 (class 0 OID 0)
-- Dependencies: 580
-- Name: TABLE vw_bank_reconciliation_management_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_management_dashboard TO freesia_app;


--
-- TOC entry 8589 (class 0 OID 0)
-- Dependencies: 592
-- Name: TABLE vw_bank_reconciliation_audit_management; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_audit_management TO freesia_app;


--
-- TOC entry 8590 (class 0 OID 0)
-- Dependencies: 598
-- Name: TABLE vw_bank_reconciliation_control_exceptions; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_control_exceptions TO freesia_app;


--
-- TOC entry 8591 (class 0 OID 0)
-- Dependencies: 596
-- Name: TABLE vw_bank_reconciliation_control_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_control_summary TO freesia_app;


--
-- TOC entry 8592 (class 0 OID 0)
-- Dependencies: 579
-- Name: TABLE vw_bank_reconciliation_detail; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_detail TO freesia_app;


--
-- TOC entry 8593 (class 0 OID 0)
-- Dependencies: 576
-- Name: TABLE vw_bank_reconciliation_exception_register; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_exception_register TO freesia_app;


--
-- TOC entry 8594 (class 0 OID 0)
-- Dependencies: 597
-- Name: TABLE vw_bank_reconciliation_readiness; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_readiness TO freesia_app;


--
-- TOC entry 8595 (class 0 OID 0)
-- Dependencies: 599
-- Name: TABLE vw_bank_reconciliation_financial_control_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_financial_control_dashboard TO freesia_app;


--
-- TOC entry 8596 (class 0 OID 0)
-- Dependencies: 595
-- Name: TABLE vw_bank_reconciliation_lifecycle_audit; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_lifecycle_audit TO freesia_app;


--
-- TOC entry 8597 (class 0 OID 0)
-- Dependencies: 573
-- Name: TABLE vw_bank_reconciliation_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_reconciliation_summary TO freesia_app;


--
-- TOC entry 8598 (class 0 OID 0)
-- Dependencies: 589
-- Name: TABLE vw_bank_statement_closure_audit_history; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_statement_closure_audit_history TO freesia_app;


--
-- TOC entry 8599 (class 0 OID 0)
-- Dependencies: 590
-- Name: TABLE vw_bank_statement_reopening_audit; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_statement_reopening_audit TO freesia_app;


--
-- TOC entry 8600 (class 0 OID 0)
-- Dependencies: 591
-- Name: TABLE vw_bank_transaction_correction_audit; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_bank_transaction_correction_audit TO freesia_app;


--
-- TOC entry 8601 (class 0 OID 0)
-- Dependencies: 238
-- Name: TABLE customers; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customers TO freesia_app;


--
-- TOC entry 8602 (class 0 OID 0)
-- Dependencies: 541
-- Name: TABLE vw_customer_collection_report; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_customer_collection_report TO freesia_app;


--
-- TOC entry 8603 (class 0 OID 0)
-- Dependencies: 458
-- Name: TABLE goods_receipt_items; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.goods_receipt_items TO freesia_app;


--
-- TOC entry 8604 (class 0 OID 0)
-- Dependencies: 456
-- Name: TABLE goods_receipts; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.goods_receipts TO freesia_app;


--
-- TOC entry 8605 (class 0 OID 0)
-- Dependencies: 551
-- Name: TABLE vw_procurement_performance; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_procurement_performance TO freesia_app;


--
-- TOC entry 8606 (class 0 OID 0)
-- Dependencies: 554
-- Name: TABLE vw_procurement_dashboard_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_procurement_dashboard_summary TO freesia_app;


--
-- TOC entry 8607 (class 0 OID 0)
-- Dependencies: 553
-- Name: TABLE vw_supplier_delivery_performance; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_delivery_performance TO freesia_app;


--
-- TOC entry 8608 (class 0 OID 0)
-- Dependencies: 555
-- Name: TABLE vw_supplier_performance_v2; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_performance_v2 TO freesia_app;


--
-- TOC entry 8609 (class 0 OID 0)
-- Dependencies: 556
-- Name: TABLE vw_supplier_management_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_management_dashboard TO freesia_app;


--
-- TOC entry 8610 (class 0 OID 0)
-- Dependencies: 557
-- Name: TABLE vw_procurement_management_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_procurement_management_dashboard TO freesia_app;


--
-- TOC entry 8611 (class 0 OID 0)
-- Dependencies: 563
-- Name: TABLE vw_supplier_payment_planning; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_payment_planning TO freesia_app;


--
-- TOC entry 8612 (class 0 OID 0)
-- Dependencies: 564
-- Name: TABLE vw_supplier_cash_requirements_forecast; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_cash_requirements_forecast TO freesia_app;


--
-- TOC entry 8613 (class 0 OID 0)
-- Dependencies: 565
-- Name: TABLE vw_finance_management_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_finance_management_dashboard TO freesia_app;


--
-- TOC entry 8614 (class 0 OID 0)
-- Dependencies: 607
-- Name: TABLE vw_financial_period_bank_reconciliation; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_bank_reconciliation TO freesia_app;


--
-- TOC entry 8615 (class 0 OID 0)
-- Dependencies: 606
-- Name: TABLE vw_financial_period_checklist_progress; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_checklist_progress TO freesia_app;


--
-- TOC entry 8616 (class 0 OID 0)
-- Dependencies: 619
-- Name: TABLE vw_financial_period_close_management_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_close_management_dashboard TO freesia_app;


--
-- TOC entry 8617 (class 0 OID 0)
-- Dependencies: 608
-- Name: TABLE vw_financial_period_control_audit; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_control_audit TO freesia_app;


--
-- TOC entry 8618 (class 0 OID 0)
-- Dependencies: 616
-- Name: TABLE vw_financial_period_follow_up_details; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_details TO freesia_app;


--
-- TOC entry 8619 (class 0 OID 0)
-- Dependencies: 620
-- Name: TABLE vw_financial_period_follow_up_employee_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_employee_dashboard TO freesia_app;


--
-- TOC entry 8620 (class 0 OID 0)
-- Dependencies: 615
-- Name: TABLE vw_financial_period_follow_up_summary; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_follow_up_summary TO freesia_app;


--
-- TOC entry 8621 (class 0 OID 0)
-- Dependencies: 621
-- Name: TABLE vw_financial_period_management_action_list; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_management_action_list TO freesia_app;


--
-- TOC entry 8622 (class 0 OID 0)
-- Dependencies: 622
-- Name: TABLE vw_financial_period_management_risk_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_management_risk_dashboard TO freesia_app;


--
-- TOC entry 8623 (class 0 OID 0)
-- Dependencies: 623
-- Name: TABLE vw_financial_period_risk_by_control_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_financial_period_risk_by_control_dashboard TO freesia_app;


--
-- TOC entry 8624 (class 0 OID 0)
-- Dependencies: 244
-- Name: TABLE customer_orders; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_orders TO freesia_app;


--
-- TOC entry 8625 (class 0 OID 0)
-- Dependencies: 248
-- Name: TABLE order_items; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_items TO freesia_app;


--
-- TOC entry 8626 (class 0 OID 0)
-- Dependencies: 540
-- Name: TABLE vw_management_sales_report; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.vw_management_sales_report TO freesia_app;


--
-- TOC entry 8627 (class 0 OID 0)
-- Dependencies: 542
-- Name: TABLE vw_management_kpi_dashboard; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_management_kpi_dashboard TO freesia_app;


--
-- TOC entry 8628 (class 0 OID 0)
-- Dependencies: 560
-- Name: TABLE vw_supplier_accounts_payable; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_accounts_payable TO freesia_app;


--
-- TOC entry 8629 (class 0 OID 0)
-- Dependencies: 572
-- Name: TABLE vw_supplier_payment_bank_matching; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_payment_bank_matching TO freesia_app;


--
-- TOC entry 8630 (class 0 OID 0)
-- Dependencies: 552
-- Name: TABLE vw_supplier_performance; Type: ACL; Schema: finance; Owner: postgres
--

GRANT SELECT ON TABLE finance.vw_supplier_performance TO freesia_app;


--
-- TOC entry 8631 (class 0 OID 0)
-- Dependencies: 230
-- Name: TABLE employee_attendance; Type: ACL; Schema: hr; Owner: postgres
--

GRANT SELECT ON TABLE hr.employee_attendance TO freesia_app;


--
-- TOC entry 8632 (class 0 OID 0)
-- Dependencies: 232
-- Name: TABLE employee_leave_requests; Type: ACL; Schema: hr; Owner: postgres
--

GRANT SELECT ON TABLE hr.employee_leave_requests TO freesia_app;


--
-- TOC entry 8633 (class 0 OID 0)
-- Dependencies: 234
-- Name: TABLE employee_payroll; Type: ACL; Schema: hr; Owner: postgres
--

GRANT SELECT ON TABLE hr.employee_payroll TO freesia_app;


--
-- TOC entry 8634 (class 0 OID 0)
-- Dependencies: 236
-- Name: TABLE salary_payments; Type: ACL; Schema: hr; Owner: postgres
--

GRANT SELECT ON TABLE hr.salary_payments TO freesia_app;


--
-- TOC entry 8635 (class 0 OID 0)
-- Dependencies: 464
-- Name: TABLE batch_storage; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.batch_storage TO freesia_app;


--
-- TOC entry 8636 (class 0 OID 0)
-- Dependencies: 508
-- Name: TABLE cycle_count_schedules; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.cycle_count_schedules TO freesia_app;


--
-- TOC entry 8637 (class 0 OID 0)
-- Dependencies: 484
-- Name: TABLE expired_stock; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.expired_stock TO freesia_app;


--
-- TOC entry 8638 (class 0 OID 0)
-- Dependencies: 502
-- Name: TABLE expiry_monitoring; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.expiry_monitoring TO freesia_app;


--
-- TOC entry 8639 (class 0 OID 0)
-- Dependencies: 492
-- Name: TABLE inventory_approvals; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.inventory_approvals TO freesia_app;


--
-- TOC entry 8640 (class 0 OID 0)
-- Dependencies: 494
-- Name: TABLE inventory_audit_logs; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.inventory_audit_logs TO freesia_app;


--
-- TOC entry 8641 (class 0 OID 0)
-- Dependencies: 490
-- Name: TABLE inventory_documents; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.inventory_documents TO freesia_app;


--
-- TOC entry 8642 (class 0 OID 0)
-- Dependencies: 500
-- Name: TABLE inventory_valuations; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.inventory_valuations TO freesia_app;


--
-- TOC entry 8643 (class 0 OID 0)
-- Dependencies: 438
-- Name: TABLE item_categories; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.item_categories TO freesia_app;


--
-- TOC entry 8644 (class 0 OID 0)
-- Dependencies: 498
-- Name: TABLE item_costs; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.item_costs TO freesia_app;


--
-- TOC entry 8645 (class 0 OID 0)
-- Dependencies: 496
-- Name: TABLE item_reorder_settings; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.item_reorder_settings TO freesia_app;


--
-- TOC entry 8646 (class 0 OID 0)
-- Dependencies: 446
-- Name: TABLE item_unit_conversions; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.item_unit_conversions TO freesia_app;


--
-- TOC entry 8647 (class 0 OID 0)
-- Dependencies: 444
-- Name: TABLE items; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.items TO freesia_app;


--
-- TOC entry 8648 (class 0 OID 0)
-- Dependencies: 544
-- Name: TABLE meal_inventory_mappings; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.meal_inventory_mappings TO freesia_app;


--
-- TOC entry 8650 (class 0 OID 0)
-- Dependencies: 548
-- Name: TABLE quality_releases; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.quality_releases TO freesia_app;


--
-- TOC entry 8651 (class 0 OID 0)
-- Dependencies: 510
-- Name: TABLE reorder_history; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.reorder_history TO freesia_app;


--
-- TOC entry 8652 (class 0 OID 0)
-- Dependencies: 472
-- Name: TABLE stock_adjustments; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_adjustments TO freesia_app;


--
-- TOC entry 8653 (class 0 OID 0)
-- Dependencies: 478
-- Name: TABLE stock_alerts; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_alerts TO freesia_app;


--
-- TOC entry 8654 (class 0 OID 0)
-- Dependencies: 452
-- Name: TABLE stock_balances; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_balances TO freesia_app;


--
-- TOC entry 8655 (class 0 OID 0)
-- Dependencies: 462
-- Name: TABLE stock_batches; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_batches TO freesia_app;


--
-- TOC entry 8656 (class 0 OID 0)
-- Dependencies: 468
-- Name: TABLE stock_issues; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_issues TO freesia_app;


--
-- TOC entry 8657 (class 0 OID 0)
-- Dependencies: 512
-- Name: TABLE stock_movement_approvals; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_movement_approvals TO freesia_app;


--
-- TOC entry 8658 (class 0 OID 0)
-- Dependencies: 454
-- Name: TABLE stock_movements; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_movements TO freesia_app;


--
-- TOC entry 8659 (class 0 OID 0)
-- Dependencies: 460
-- Name: TABLE stock_receipt_inspections; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_receipt_inspections TO freesia_app;


--
-- TOC entry 8660 (class 0 OID 0)
-- Dependencies: 506
-- Name: TABLE stock_reconciliation_items; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_reconciliation_items TO freesia_app;


--
-- TOC entry 8661 (class 0 OID 0)
-- Dependencies: 504
-- Name: TABLE stock_reconciliations; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_reconciliations TO freesia_app;


--
-- TOC entry 8662 (class 0 OID 0)
-- Dependencies: 480
-- Name: TABLE stock_replenishment_requests; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_replenishment_requests TO freesia_app;


--
-- TOC entry 8663 (class 0 OID 0)
-- Dependencies: 466
-- Name: TABLE stock_reservations; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_reservations TO freesia_app;


--
-- TOC entry 8664 (class 0 OID 0)
-- Dependencies: 470
-- Name: TABLE stock_returns; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_returns TO freesia_app;


--
-- TOC entry 8665 (class 0 OID 0)
-- Dependencies: 514
-- Name: TABLE stock_transfer_history; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_transfer_history TO freesia_app;


--
-- TOC entry 8666 (class 0 OID 0)
-- Dependencies: 486
-- Name: TABLE stock_transfers; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_transfers TO freesia_app;


--
-- TOC entry 8667 (class 0 OID 0)
-- Dependencies: 482
-- Name: TABLE stock_wastage; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stock_wastage TO freesia_app;


--
-- TOC entry 8668 (class 0 OID 0)
-- Dependencies: 476
-- Name: TABLE stocktake_items; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stocktake_items TO freesia_app;


--
-- TOC entry 8669 (class 0 OID 0)
-- Dependencies: 474
-- Name: TABLE stocktakes; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.stocktakes TO freesia_app;


--
-- TOC entry 8670 (class 0 OID 0)
-- Dependencies: 450
-- Name: TABLE storage_locations; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.storage_locations TO freesia_app;


--
-- TOC entry 8671 (class 0 OID 0)
-- Dependencies: 488
-- Name: TABLE temperature_logs; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.temperature_logs TO freesia_app;


--
-- TOC entry 8672 (class 0 OID 0)
-- Dependencies: 442
-- Name: TABLE unit_conversions; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.unit_conversions TO freesia_app;


--
-- TOC entry 8673 (class 0 OID 0)
-- Dependencies: 440
-- Name: TABLE units_of_measure; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.units_of_measure TO freesia_app;


--
-- TOC entry 8674 (class 0 OID 0)
-- Dependencies: 550
-- Name: TABLE vw_inventory_performance; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.vw_inventory_performance TO freesia_app;


--
-- TOC entry 8675 (class 0 OID 0)
-- Dependencies: 448
-- Name: TABLE warehouses; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.warehouses TO freesia_app;


--
-- TOC entry 8676 (class 0 OID 0)
-- Dependencies: 538
-- Name: TABLE vw_inventory_valuation_report; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.vw_inventory_valuation_report TO freesia_app;


--
-- TOC entry 8677 (class 0 OID 0)
-- Dependencies: 539
-- Name: TABLE vw_inventory_valuation_summary; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.vw_inventory_valuation_summary TO freesia_app;


--
-- TOC entry 8678 (class 0 OID 0)
-- Dependencies: 516
-- Name: TABLE vw_low_stock; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.vw_low_stock TO freesia_app;


--
-- TOC entry 8679 (class 0 OID 0)
-- Dependencies: 515
-- Name: TABLE vw_stock_summary; Type: ACL; Schema: inventory; Owner: postgres
--

GRANT SELECT ON TABLE inventory.vw_stock_summary TO freesia_app;


--
-- TOC entry 8680 (class 0 OID 0)
-- Dependencies: 530
-- Name: TABLE equipment; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.equipment TO freesia_app;


--
-- TOC entry 8681 (class 0 OID 0)
-- Dependencies: 532
-- Name: TABLE equipment_maintenance; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.equipment_maintenance TO freesia_app;


--
-- TOC entry 8682 (class 0 OID 0)
-- Dependencies: 524
-- Name: TABLE ingredient_usage; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.ingredient_usage TO freesia_app;


--
-- TOC entry 8683 (class 0 OID 0)
-- Dependencies: 546
-- Name: TABLE production_batches; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.production_batches TO freesia_app;


--
-- TOC entry 8685 (class 0 OID 0)
-- Dependencies: 522
-- Name: TABLE production_orders; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.production_orders TO freesia_app;


--
-- TOC entry 8686 (class 0 OID 0)
-- Dependencies: 528
-- Name: TABLE quality_inspections; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.quality_inspections TO freesia_app;


--
-- TOC entry 8687 (class 0 OID 0)
-- Dependencies: 520
-- Name: TABLE recipe_ingredients; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.recipe_ingredients TO freesia_app;


--
-- TOC entry 8688 (class 0 OID 0)
-- Dependencies: 518
-- Name: TABLE recipes; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.recipes TO freesia_app;


--
-- TOC entry 8689 (class 0 OID 0)
-- Dependencies: 526
-- Name: TABLE vw_ingredient_variance; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.vw_ingredient_variance TO freesia_app;


--
-- TOC entry 8690 (class 0 OID 0)
-- Dependencies: 537
-- Name: TABLE vw_management_production_report; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.vw_management_production_report TO freesia_app;


--
-- TOC entry 8691 (class 0 OID 0)
-- Dependencies: 549
-- Name: TABLE vw_production_quality_performance; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.vw_production_quality_performance TO freesia_app;


--
-- TOC entry 8692 (class 0 OID 0)
-- Dependencies: 525
-- Name: TABLE vw_production_summary; Type: ACL; Schema: production; Owner: postgres
--

GRANT SELECT ON TABLE production.vw_production_summary TO freesia_app;


--
-- TOC entry 8693 (class 0 OID 0)
-- Dependencies: 242
-- Name: TABLE customer_addresses; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_addresses TO freesia_app;


--
-- TOC entry 8694 (class 0 OID 0)
-- Dependencies: 268
-- Name: TABLE customer_communications; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_communications TO freesia_app;


--
-- TOC entry 8695 (class 0 OID 0)
-- Dependencies: 264
-- Name: TABLE customer_complaints; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_complaints TO freesia_app;


--
-- TOC entry 8696 (class 0 OID 0)
-- Dependencies: 240
-- Name: TABLE customer_contacts; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_contacts TO freesia_app;


--
-- TOC entry 8697 (class 0 OID 0)
-- Dependencies: 266
-- Name: TABLE customer_feedback; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_feedback TO freesia_app;


--
-- TOC entry 8698 (class 0 OID 0)
-- Dependencies: 270
-- Name: TABLE customer_follow_ups; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.customer_follow_ups TO freesia_app;


--
-- TOC entry 8699 (class 0 OID 0)
-- Dependencies: 278
-- Name: TABLE delivery_attempts; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.delivery_attempts TO freesia_app;


--
-- TOC entry 8700 (class 0 OID 0)
-- Dependencies: 282
-- Name: TABLE delivery_confirmations; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.delivery_confirmations TO freesia_app;


--
-- TOC entry 8701 (class 0 OID 0)
-- Dependencies: 284
-- Name: TABLE delivery_expenses; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.delivery_expenses TO freesia_app;


--
-- TOC entry 8702 (class 0 OID 0)
-- Dependencies: 286
-- Name: TABLE delivery_packaging; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.delivery_packaging TO freesia_app;


--
-- TOC entry 8703 (class 0 OID 0)
-- Dependencies: 288
-- Name: TABLE delivery_status_history; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.delivery_status_history TO freesia_app;


--
-- TOC entry 8704 (class 0 OID 0)
-- Dependencies: 246
-- Name: TABLE meals; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.meals TO freesia_app;


--
-- TOC entry 8705 (class 0 OID 0)
-- Dependencies: 296
-- Name: TABLE order_approvals; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_approvals TO freesia_app;


--
-- TOC entry 8706 (class 0 OID 0)
-- Dependencies: 294
-- Name: TABLE order_assignments; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_assignments TO freesia_app;


--
-- TOC entry 8707 (class 0 OID 0)
-- Dependencies: 272
-- Name: TABLE order_audit_log; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_audit_log TO freesia_app;


--
-- TOC entry 8708 (class 0 OID 0)
-- Dependencies: 258
-- Name: TABLE order_cancellations; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_cancellations TO freesia_app;


--
-- TOC entry 8709 (class 0 OID 0)
-- Dependencies: 260
-- Name: TABLE order_confirmations; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_confirmations TO freesia_app;


--
-- TOC entry 8710 (class 0 OID 0)
-- Dependencies: 276
-- Name: TABLE order_deliveries; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_deliveries TO freesia_app;


--
-- TOC entry 8711 (class 0 OID 0)
-- Dependencies: 252
-- Name: TABLE order_delivery_addresses; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_delivery_addresses TO freesia_app;


--
-- TOC entry 8712 (class 0 OID 0)
-- Dependencies: 274
-- Name: TABLE order_documents; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_documents TO freesia_app;


--
-- TOC entry 8713 (class 0 OID 0)
-- Dependencies: 290
-- Name: TABLE order_internal_notes; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_internal_notes TO freesia_app;


--
-- TOC entry 8714 (class 0 OID 0)
-- Dependencies: 250
-- Name: TABLE order_item_customisations; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_item_customisations TO freesia_app;


--
-- TOC entry 8715 (class 0 OID 0)
-- Dependencies: 256
-- Name: TABLE order_modification_requests; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_modification_requests TO freesia_app;


--
-- TOC entry 8716 (class 0 OID 0)
-- Dependencies: 262
-- Name: TABLE order_price_adjustments; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_price_adjustments TO freesia_app;


--
-- TOC entry 8717 (class 0 OID 0)
-- Dependencies: 292
-- Name: TABLE order_priorities; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_priorities TO freesia_app;


--
-- TOC entry 8718 (class 0 OID 0)
-- Dependencies: 302
-- Name: TABLE order_sources; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_sources TO freesia_app;


--
-- TOC entry 8719 (class 0 OID 0)
-- Dependencies: 254
-- Name: TABLE order_status_history; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_status_history TO freesia_app;


--
-- TOC entry 8720 (class 0 OID 0)
-- Dependencies: 300
-- Name: TABLE order_tag_assignments; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_tag_assignments TO freesia_app;


--
-- TOC entry 8721 (class 0 OID 0)
-- Dependencies: 298
-- Name: TABLE order_tags; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.order_tags TO freesia_app;


--
-- TOC entry 8722 (class 0 OID 0)
-- Dependencies: 280
-- Name: TABLE returned_meal_inspections; Type: ACL; Schema: sales; Owner: postgres
--

GRANT SELECT ON TABLE sales.returned_meal_inspections TO freesia_app;


--
-- TOC entry 3212 (class 826 OID 38218)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: core; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA core GRANT SELECT ON TABLES TO freesia_app;


--
-- TOC entry 3214 (class 826 OID 38220)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: finance; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA finance GRANT SELECT ON TABLES TO freesia_app;


--
-- TOC entry 3217 (class 826 OID 38223)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: hr; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA hr GRANT SELECT ON TABLES TO freesia_app;


--
-- TOC entry 3215 (class 826 OID 38221)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: inventory; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA inventory GRANT SELECT ON TABLES TO freesia_app;


--
-- TOC entry 3216 (class 826 OID 38222)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: production; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA production GRANT SELECT ON TABLES TO freesia_app;


--
-- TOC entry 3213 (class 826 OID 38219)
-- Name: DEFAULT PRIVILEGES FOR TABLES; Type: DEFAULT ACL; Schema: sales; Owner: postgres
--

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA sales GRANT SELECT ON TABLES TO freesia_app;


-- Completed on 2026-11-29 14:10:59

--
-- PostgreSQL database dump complete
--


