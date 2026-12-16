SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: active_storage_attachments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_attachments (
    id bigint NOT NULL,
    name character varying NOT NULL,
    record_type character varying NOT NULL,
    record_id bigint NOT NULL,
    blob_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_attachments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_attachments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_attachments_id_seq OWNED BY public.active_storage_attachments.id;


--
-- Name: active_storage_blobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_blobs (
    id bigint NOT NULL,
    key character varying NOT NULL,
    filename character varying NOT NULL,
    content_type character varying,
    metadata text,
    service_name character varying NOT NULL,
    byte_size bigint NOT NULL,
    checksum character varying,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_blobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_blobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_blobs_id_seq OWNED BY public.active_storage_blobs.id;


--
-- Name: active_storage_variant_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.active_storage_variant_records (
    id bigint NOT NULL,
    blob_id bigint NOT NULL,
    variation_digest character varying NOT NULL
);


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.active_storage_variant_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: active_storage_variant_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.active_storage_variant_records_id_seq OWNED BY public.active_storage_variant_records.id;


--
-- Name: ai_usage_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_usage_records (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    property_id bigint,
    provider character varying NOT NULL,
    model character varying NOT NULL,
    tool_used character varying,
    input_chars integer DEFAULT 0 NOT NULL,
    output_tokens integer DEFAULT 0 NOT NULL,
    status character varying NOT NULL,
    duration_ms integer,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: ai_usage_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.ai_usage_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: ai_usage_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.ai_usage_records_id_seq OWNED BY public.ai_usage_records.id;


--
-- Name: ar_internal_metadata; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ar_internal_metadata (
    key character varying NOT NULL,
    value character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_logs (
    id bigint NOT NULL,
    actor_id bigint,
    actor_role character varying,
    property_id bigint,
    action character varying NOT NULL,
    resource_type character varying NOT NULL,
    resource_id bigint,
    request_id character varying,
    ip_address character varying,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: audit_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_logs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;


--
-- Name: billing_adjustments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.billing_adjustments (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    billing_id bigint NOT NULL,
    amount_paise bigint NOT NULL,
    reason text NOT NULL,
    created_by_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.billing_adjustments FORCE ROW LEVEL SECURITY;


--
-- Name: billing_adjustments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.billing_adjustments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: billing_adjustments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.billing_adjustments_id_seq OWNED BY public.billing_adjustments.id;


--
-- Name: billing_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.billing_items (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    billing_id bigint NOT NULL,
    description character varying NOT NULL,
    category character varying DEFAULT 'other'::character varying NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    unit_amount_paise bigint NOT NULL,
    total_paise bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_billing_items_amounts CHECK (((quantity > 0) AND (unit_amount_paise >= 0) AND (total_paise >= 0)))
);

ALTER TABLE ONLY public.billing_items FORCE ROW LEVEL SECURITY;


--
-- Name: billing_items_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.billing_items_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: billing_items_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.billing_items_id_seq OWNED BY public.billing_items.id;


--
-- Name: billings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.billings (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    occupancy_id bigint NOT NULL,
    primary_resident_id bigint NOT NULL,
    bill_number character varying NOT NULL,
    billing_period character varying NOT NULL,
    issue_date date,
    due_date date NOT NULL,
    currency character varying DEFAULT 'INR'::character varying NOT NULL,
    subtotal_paise bigint DEFAULT 0 NOT NULL,
    discount_paise bigint DEFAULT 0 NOT NULL,
    adjustment_paise bigint DEFAULT 0 NOT NULL,
    total_paise bigint DEFAULT 0 NOT NULL,
    paid_paise bigint DEFAULT 0 NOT NULL,
    outstanding_paise bigint DEFAULT 0 NOT NULL,
    status character varying DEFAULT 'draft'::character varying NOT NULL,
    notes text,
    issued_at timestamp(6) without time zone,
    voided_at timestamp(6) without time zone,
    void_reason text,
    created_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_billings_amounts CHECK (((subtotal_paise >= 0) AND (discount_paise >= 0) AND (total_paise >= 0) AND (paid_paise >= 0) AND (outstanding_paise >= 0))),
    CONSTRAINT chk_billings_status CHECK (((status)::text = ANY (ARRAY[('draft'::character varying)::text, ('issued'::character varying)::text, ('partially_paid'::character varying)::text, ('paid'::character varying)::text, ('overdue'::character varying)::text, ('void'::character varying)::text])))
);

ALTER TABLE ONLY public.billings FORCE ROW LEVEL SECURITY;


--
-- Name: billings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.billings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: billings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.billings_id_seq OWNED BY public.billings.id;


--
-- Name: buildings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.buildings (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    name character varying NOT NULL,
    code character varying,
    floors_count integer,
    description text,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_buildings_status CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('inactive'::character varying)::text, ('archived'::character varying)::text])))
);

ALTER TABLE ONLY public.buildings FORCE ROW LEVEL SECURITY;


--
-- Name: buildings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.buildings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: buildings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.buildings_id_seq OWNED BY public.buildings.id;


--
-- Name: curated_knowledge_entries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.curated_knowledge_entries (
    id bigint NOT NULL,
    slug character varying NOT NULL,
    category character varying NOT NULL,
    title character varying NOT NULL,
    content text NOT NULL,
    published boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: curated_knowledge_entries_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.curated_knowledge_entries_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: curated_knowledge_entries_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.curated_knowledge_entries_id_seq OWNED BY public.curated_knowledge_entries.id;


--
-- Name: document_requests; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.document_requests (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    document_requirement_id bigint NOT NULL,
    occupancy_id bigint NOT NULL,
    target_type character varying NOT NULL,
    target_user_id bigint,
    target_family_member_id bigint,
    status character varying DEFAULT 'pending'::character varying NOT NULL,
    due_date date,
    expires_at date,
    waived_reason text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_doc_requests_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('submitted'::character varying)::text, ('under_review'::character varying)::text, ('approved'::character varying)::text, ('rejected'::character varying)::text, ('resubmission_required'::character varying)::text, ('expired'::character varying)::text, ('waived'::character varying)::text]))),
    CONSTRAINT chk_doc_requests_target_type CHECK (((target_type)::text = ANY (ARRAY[('primary_resident'::character varying)::text, ('family_member'::character varying)::text, ('household'::character varying)::text])))
);

ALTER TABLE ONLY public.document_requests FORCE ROW LEVEL SECURITY;


--
-- Name: document_requests_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.document_requests_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: document_requests_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.document_requests_id_seq OWNED BY public.document_requests.id;


--
-- Name: document_requirements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.document_requirements (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    name character varying NOT NULL,
    description text,
    target_type character varying NOT NULL,
    required boolean DEFAULT true NOT NULL,
    review_required boolean DEFAULT true NOT NULL,
    deadline date,
    renewal_interval_days integer,
    allowed_formats jsonb DEFAULT '["pdf", "jpg", "jpeg", "png"]'::jsonb NOT NULL,
    max_file_size_bytes bigint DEFAULT 5242880 NOT NULL,
    applicable_unit_types jsonb DEFAULT '[]'::jsonb NOT NULL,
    applicable_unit_ids jsonb DEFAULT '[]'::jsonb NOT NULL,
    applicable_occupancy_status character varying DEFAULT 'active'::character varying NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    created_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_doc_reqs_max_size CHECK ((max_file_size_bytes > 0)),
    CONSTRAINT chk_doc_reqs_status CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('inactive'::character varying)::text, ('archived'::character varying)::text]))),
    CONSTRAINT chk_doc_reqs_target_type CHECK (((target_type)::text = ANY (ARRAY[('primary_resident'::character varying)::text, ('family_member'::character varying)::text, ('household'::character varying)::text])))
);

ALTER TABLE ONLY public.document_requirements FORCE ROW LEVEL SECURITY;


--
-- Name: document_requirements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.document_requirements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: document_requirements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.document_requirements_id_seq OWNED BY public.document_requirements.id;


--
-- Name: document_reviews; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.document_reviews (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    document_submission_id bigint NOT NULL,
    reviewer_id bigint NOT NULL,
    decision character varying NOT NULL,
    reason text,
    reviewed_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_doc_reviews_decision CHECK (((decision)::text = ANY (ARRAY[('approved'::character varying)::text, ('rejected'::character varying)::text, ('resubmission_required'::character varying)::text])))
);

ALTER TABLE ONLY public.document_reviews FORCE ROW LEVEL SECURITY;


--
-- Name: document_reviews_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.document_reviews_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: document_reviews_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.document_reviews_id_seq OWNED BY public.document_reviews.id;


--
-- Name: document_submissions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.document_submissions (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    document_request_id bigint NOT NULL,
    uploaded_by_id bigint NOT NULL,
    version_number integer NOT NULL,
    status character varying DEFAULT 'submitted'::character varying NOT NULL,
    original_filename character varying NOT NULL,
    content_type character varying NOT NULL,
    byte_size bigint NOT NULL,
    notes text,
    submitted_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_doc_submissions_status CHECK (((status)::text = ANY (ARRAY[('submitted'::character varying)::text, ('under_review'::character varying)::text, ('approved'::character varying)::text, ('rejected'::character varying)::text, ('resubmission_required'::character varying)::text])))
);

ALTER TABLE ONLY public.document_submissions FORCE ROW LEVEL SECURITY;


--
-- Name: document_submissions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.document_submissions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: document_submissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.document_submissions_id_seq OWNED BY public.document_submissions.id;


--
-- Name: family_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.family_members (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    occupancy_id bigint NOT NULL,
    primary_resident_id bigint NOT NULL,
    full_name character varying NOT NULL,
    relationship character varying NOT NULL,
    date_of_birth date,
    phone character varying,
    email character varying,
    gender character varying,
    active boolean DEFAULT true NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.family_members FORCE ROW LEVEL SECURITY;


--
-- Name: family_members_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.family_members_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: family_members_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.family_members_id_seq OWNED BY public.family_members.id;


--
-- Name: invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.invitations (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    invited_by_id bigint,
    property_id bigint,
    token_digest character varying NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    accepted_at timestamp(6) without time zone,
    revoked_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: invitations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.invitations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: invitations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.invitations_id_seq OWNED BY public.invitations.id;


--
-- Name: notification_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_preferences (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    event_type character varying NOT NULL,
    in_app_enabled boolean DEFAULT true NOT NULL,
    email_enabled boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: notification_preferences_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notification_preferences_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notification_preferences_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notification_preferences_id_seq OWNED BY public.notification_preferences.id;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id bigint NOT NULL,
    property_id bigint,
    user_id bigint NOT NULL,
    event_type character varying NOT NULL,
    title character varying NOT NULL,
    body text NOT NULL,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    read_at timestamp(6) without time zone,
    email_sent_at timestamp(6) without time zone,
    idempotency_key character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: notifications_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notifications_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notifications_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notifications_id_seq OWNED BY public.notifications.id;


--
-- Name: occupancies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.occupancies (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    unit_id bigint NOT NULL,
    primary_resident_id bigint NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    move_in_date date NOT NULL,
    move_out_date date,
    move_out_reason text,
    transferred_from_occupancy_id bigint,
    created_by_id bigint,
    closed_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_occupancies_status CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('active'::character varying)::text, ('closed'::character varying)::text, ('cancelled'::character varying)::text])))
);

ALTER TABLE ONLY public.occupancies FORCE ROW LEVEL SECURITY;


--
-- Name: occupancies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.occupancies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: occupancies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.occupancies_id_seq OWNED BY public.occupancies.id;


--
-- Name: payment_allocations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_allocations (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    payment_id bigint NOT NULL,
    billing_id bigint NOT NULL,
    amount_paise bigint NOT NULL,
    allocated_by_id bigint NOT NULL,
    allocated_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_payment_allocations_amount CHECK ((amount_paise > 0))
);

ALTER TABLE ONLY public.payment_allocations FORCE ROW LEVEL SECURITY;


--
-- Name: payment_allocations_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payment_allocations_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payment_allocations_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payment_allocations_id_seq OWNED BY public.payment_allocations.id;


--
-- Name: payment_methods; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payment_methods (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    method_type character varying NOT NULL,
    display_name character varying NOT NULL,
    upi_id character varying,
    phone_number character varying,
    account_name character varying,
    instructions text,
    active boolean DEFAULT true NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_payment_methods_type CHECK (((method_type)::text = ANY (ARRAY[('upi'::character varying)::text, ('bank_transfer'::character varying)::text, ('cash'::character varying)::text, ('cheque'::character varying)::text, ('other'::character varying)::text])))
);

ALTER TABLE ONLY public.payment_methods FORCE ROW LEVEL SECURITY;


--
-- Name: payment_methods_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payment_methods_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payment_methods_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payment_methods_id_seq OWNED BY public.payment_methods.id;


--
-- Name: payments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.payments (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    occupancy_id bigint NOT NULL,
    billing_id bigint NOT NULL,
    payment_method_id bigint,
    submitted_by_id bigint NOT NULL,
    amount_paise bigint NOT NULL,
    transaction_reference character varying NOT NULL,
    payment_date date NOT NULL,
    status character varying DEFAULT 'submitted'::character varying NOT NULL,
    resident_notes text,
    rejection_reason text,
    verified_by_id bigint,
    verified_at timestamp(6) without time zone,
    rejected_by_id bigint,
    rejected_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_payments_amount CHECK ((amount_paise > 0)),
    CONSTRAINT chk_payments_status CHECK (((status)::text = ANY (ARRAY[('submitted'::character varying)::text, ('under_review'::character varying)::text, ('verified'::character varying)::text, ('rejected'::character varying)::text, ('cancelled'::character varying)::text])))
);

ALTER TABLE ONLY public.payments FORCE ROW LEVEL SECURITY;


--
-- Name: payments_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.payments_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: payments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.payments_id_seq OWNED BY public.payments.id;


--
-- Name: platform_settings; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.platform_settings (
    id bigint NOT NULL,
    key character varying NOT NULL,
    value jsonb DEFAULT '{}'::jsonb NOT NULL,
    updated_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: platform_settings_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.platform_settings_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: platform_settings_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.platform_settings_id_seq OWNED BY public.platform_settings.id;


--
-- Name: policies; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.policies (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    title character varying NOT NULL,
    category character varying DEFAULT 'general'::character varying NOT NULL,
    status character varying DEFAULT 'draft'::character varying NOT NULL,
    requires_acknowledgement boolean DEFAULT true NOT NULL,
    current_version_id bigint,
    created_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_policies_status CHECK (((status)::text = ANY (ARRAY[('draft'::character varying)::text, ('published'::character varying)::text, ('archived'::character varying)::text])))
);

ALTER TABLE ONLY public.policies FORCE ROW LEVEL SECURITY;


--
-- Name: policies_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.policies_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: policies_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.policies_id_seq OWNED BY public.policies.id;


--
-- Name: policy_acknowledgements; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.policy_acknowledgements (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    policy_version_id bigint NOT NULL,
    occupancy_id bigint NOT NULL,
    user_id bigint NOT NULL,
    acknowledged_at timestamp(6) without time zone NOT NULL,
    ip_address character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.policy_acknowledgements FORCE ROW LEVEL SECURITY;


--
-- Name: policy_acknowledgements_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.policy_acknowledgements_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: policy_acknowledgements_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.policy_acknowledgements_id_seq OWNED BY public.policy_acknowledgements.id;


--
-- Name: policy_versions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.policy_versions (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    policy_id bigint NOT NULL,
    version_number integer NOT NULL,
    title character varying NOT NULL,
    body text NOT NULL,
    effective_date date NOT NULL,
    published_at timestamp(6) without time zone,
    published_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);

ALTER TABLE ONLY public.policy_versions FORCE ROW LEVEL SECURITY;


--
-- Name: policy_versions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.policy_versions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: policy_versions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.policy_versions_id_seq OWNED BY public.policy_versions.id;


--
-- Name: properties; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.properties (
    id bigint NOT NULL,
    name character varying NOT NULL,
    code character varying NOT NULL,
    property_type character varying DEFAULT 'apartment_complex'::character varying NOT NULL,
    address_line_1 character varying,
    address_line_2 character varying,
    city character varying,
    state character varying,
    postal_code character varying,
    country character varying DEFAULT 'India'::character varying NOT NULL,
    status character varying DEFAULT 'active'::character varying NOT NULL,
    settings jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_by_id bigint,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_properties_status CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('inactive'::character varying)::text, ('archived'::character varying)::text]))),
    CONSTRAINT chk_properties_type CHECK (((property_type)::text = ANY (ARRAY[('apartment_complex'::character varying)::text, ('independent_houses'::character varying)::text, ('mixed'::character varying)::text, ('pg_hostel'::character varying)::text])))
);


--
-- Name: properties_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.properties_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: properties_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.properties_id_seq OWNED BY public.properties.id;


--
-- Name: property_admins; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.property_admins (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    property_id bigint NOT NULL,
    assigned_by_id bigint,
    active boolean DEFAULT true NOT NULL,
    assigned_at timestamp(6) without time zone NOT NULL,
    revoked_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: property_admins_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.property_admins_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: property_admins_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.property_admins_id_seq OWNED BY public.property_admins.id;


--
-- Name: resident_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.resident_profiles (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    emergency_contact_name character varying,
    emergency_contact_phone character varying,
    occupation character varying,
    permanent_address text,
    notes text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: resident_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.resident_profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: resident_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.resident_profiles_id_seq OWNED BY public.resident_profiles.id;


--
-- Name: schema_migrations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.schema_migrations (
    version character varying NOT NULL
);


--
-- Name: solid_queue_batch_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_batch_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    batch_id bigint NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_batch_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_batch_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_batch_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_batch_executions_id_seq OWNED BY public.solid_queue_batch_executions.id;


--
-- Name: solid_queue_batches; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_batches (
    id bigint NOT NULL,
    active_job_batch_id character varying,
    description character varying,
    on_finish text,
    on_success text,
    on_failure text,
    metadata text,
    total_jobs integer DEFAULT 0 NOT NULL,
    completed_jobs integer DEFAULT 0 NOT NULL,
    failed_jobs integer DEFAULT 0 NOT NULL,
    enqueued_at timestamp(6) without time zone,
    finished_at timestamp(6) without time zone,
    failed_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_batches_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_batches_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_batches_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_batches_id_seq OWNED BY public.solid_queue_batches.id;


--
-- Name: solid_queue_blocked_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_blocked_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    concurrency_key character varying NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_blocked_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_blocked_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_blocked_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_blocked_executions_id_seq OWNED BY public.solid_queue_blocked_executions.id;


--
-- Name: solid_queue_claimed_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_claimed_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    process_id bigint,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_claimed_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_claimed_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_claimed_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_claimed_executions_id_seq OWNED BY public.solid_queue_claimed_executions.id;


--
-- Name: solid_queue_failed_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_failed_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    error text,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_failed_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_failed_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_failed_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_failed_executions_id_seq OWNED BY public.solid_queue_failed_executions.id;


--
-- Name: solid_queue_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_jobs (
    id bigint NOT NULL,
    queue_name character varying NOT NULL,
    class_name character varying NOT NULL,
    arguments text,
    priority integer DEFAULT 0 NOT NULL,
    active_job_id character varying,
    scheduled_at timestamp(6) without time zone,
    finished_at timestamp(6) without time zone,
    concurrency_key character varying,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    batch_id bigint
);


--
-- Name: solid_queue_jobs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_jobs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_jobs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_jobs_id_seq OWNED BY public.solid_queue_jobs.id;


--
-- Name: solid_queue_pauses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_pauses (
    id bigint NOT NULL,
    queue_name character varying NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_pauses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_pauses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_pauses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_pauses_id_seq OWNED BY public.solid_queue_pauses.id;


--
-- Name: solid_queue_processes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_processes (
    id bigint NOT NULL,
    kind character varying NOT NULL,
    last_heartbeat_at timestamp(6) without time zone NOT NULL,
    supervisor_id bigint,
    pid integer NOT NULL,
    hostname character varying,
    metadata text,
    created_at timestamp(6) without time zone NOT NULL,
    name character varying NOT NULL
);


--
-- Name: solid_queue_processes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_processes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_processes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_processes_id_seq OWNED BY public.solid_queue_processes.id;


--
-- Name: solid_queue_ready_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_ready_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_ready_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_ready_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_ready_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_ready_executions_id_seq OWNED BY public.solid_queue_ready_executions.id;


--
-- Name: solid_queue_recurring_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_recurring_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    task_key character varying NOT NULL,
    run_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_recurring_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_recurring_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_recurring_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_recurring_executions_id_seq OWNED BY public.solid_queue_recurring_executions.id;


--
-- Name: solid_queue_recurring_tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_recurring_tasks (
    id bigint NOT NULL,
    key character varying NOT NULL,
    schedule character varying NOT NULL,
    command character varying(2048),
    class_name character varying,
    arguments text,
    queue_name character varying,
    priority integer DEFAULT 0,
    static boolean DEFAULT true NOT NULL,
    description text,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_recurring_tasks_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_recurring_tasks_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_recurring_tasks_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_recurring_tasks_id_seq OWNED BY public.solid_queue_recurring_tasks.id;


--
-- Name: solid_queue_scheduled_executions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_scheduled_executions (
    id bigint NOT NULL,
    job_id bigint NOT NULL,
    queue_name character varying NOT NULL,
    priority integer DEFAULT 0 NOT NULL,
    scheduled_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_scheduled_executions_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_scheduled_executions_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_scheduled_executions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_scheduled_executions_id_seq OWNED BY public.solid_queue_scheduled_executions.id;


--
-- Name: solid_queue_semaphores; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.solid_queue_semaphores (
    id bigint NOT NULL,
    key character varying NOT NULL,
    value integer DEFAULT 1 NOT NULL,
    expires_at timestamp(6) without time zone NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL
);


--
-- Name: solid_queue_semaphores_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.solid_queue_semaphores_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: solid_queue_semaphores_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.solid_queue_semaphores_id_seq OWNED BY public.solid_queue_semaphores.id;


--
-- Name: units; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.units (
    id bigint NOT NULL,
    property_id bigint NOT NULL,
    building_id bigint,
    unit_number character varying NOT NULL,
    unit_type character varying DEFAULT 'flat'::character varying NOT NULL,
    floor integer,
    occupancy_status character varying DEFAULT 'available'::character varying NOT NULL,
    description text,
    metadata jsonb DEFAULT '{}'::jsonb NOT NULL,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_units_occupancy_status CHECK (((occupancy_status)::text = ANY (ARRAY[('available'::character varying)::text, ('occupied'::character varying)::text, ('reserved'::character varying)::text, ('maintenance'::character varying)::text, ('inactive'::character varying)::text]))),
    CONSTRAINT chk_units_type CHECK (((unit_type)::text = ANY (ARRAY[('house'::character varying)::text, ('flat'::character varying)::text, ('apartment'::character varying)::text, ('room'::character varying)::text, ('commercial'::character varying)::text, ('other'::character varying)::text])))
);

ALTER TABLE ONLY public.units FORCE ROW LEVEL SECURITY;


--
-- Name: units_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.units_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: units_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.units_id_seq OWNED BY public.units.id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id bigint NOT NULL,
    email character varying NOT NULL,
    full_name character varying NOT NULL,
    phone character varying,
    password_digest character varying NOT NULL,
    role character varying NOT NULL,
    status character varying DEFAULT 'pending_activation'::character varying NOT NULL,
    password_reset_token_digest character varying,
    password_reset_sent_at timestamp(6) without time zone,
    last_login_at timestamp(6) without time zone,
    created_at timestamp(6) without time zone NOT NULL,
    updated_at timestamp(6) without time zone NOT NULL,
    CONSTRAINT chk_users_role CHECK (((role)::text = ANY (ARRAY[('super_admin'::character varying)::text, ('property_admin'::character varying)::text, ('primary_resident'::character varying)::text]))),
    CONSTRAINT chk_users_status CHECK (((status)::text = ANY (ARRAY[('pending_activation'::character varying)::text, ('active'::character varying)::text, ('suspended'::character varying)::text, ('deactivated'::character varying)::text])))
);


--
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- Name: active_storage_attachments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments ALTER COLUMN id SET DEFAULT nextval('public.active_storage_attachments_id_seq'::regclass);


--
-- Name: active_storage_blobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs ALTER COLUMN id SET DEFAULT nextval('public.active_storage_blobs_id_seq'::regclass);


--
-- Name: active_storage_variant_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records ALTER COLUMN id SET DEFAULT nextval('public.active_storage_variant_records_id_seq'::regclass);


--
-- Name: ai_usage_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_records ALTER COLUMN id SET DEFAULT nextval('public.ai_usage_records_id_seq'::regclass);


--
-- Name: audit_logs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);


--
-- Name: billing_adjustments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_adjustments ALTER COLUMN id SET DEFAULT nextval('public.billing_adjustments_id_seq'::regclass);


--
-- Name: billing_items id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_items ALTER COLUMN id SET DEFAULT nextval('public.billing_items_id_seq'::regclass);


--
-- Name: billings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings ALTER COLUMN id SET DEFAULT nextval('public.billings_id_seq'::regclass);


--
-- Name: buildings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.buildings ALTER COLUMN id SET DEFAULT nextval('public.buildings_id_seq'::regclass);


--
-- Name: curated_knowledge_entries id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curated_knowledge_entries ALTER COLUMN id SET DEFAULT nextval('public.curated_knowledge_entries_id_seq'::regclass);


--
-- Name: document_requests id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests ALTER COLUMN id SET DEFAULT nextval('public.document_requests_id_seq'::regclass);


--
-- Name: document_requirements id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requirements ALTER COLUMN id SET DEFAULT nextval('public.document_requirements_id_seq'::regclass);


--
-- Name: document_reviews id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_reviews ALTER COLUMN id SET DEFAULT nextval('public.document_reviews_id_seq'::regclass);


--
-- Name: document_submissions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_submissions ALTER COLUMN id SET DEFAULT nextval('public.document_submissions_id_seq'::regclass);


--
-- Name: family_members id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.family_members ALTER COLUMN id SET DEFAULT nextval('public.family_members_id_seq'::regclass);


--
-- Name: invitations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations ALTER COLUMN id SET DEFAULT nextval('public.invitations_id_seq'::regclass);


--
-- Name: notification_preferences id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences ALTER COLUMN id SET DEFAULT nextval('public.notification_preferences_id_seq'::regclass);


--
-- Name: notifications id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications ALTER COLUMN id SET DEFAULT nextval('public.notifications_id_seq'::regclass);


--
-- Name: occupancies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies ALTER COLUMN id SET DEFAULT nextval('public.occupancies_id_seq'::regclass);


--
-- Name: payment_allocations id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations ALTER COLUMN id SET DEFAULT nextval('public.payment_allocations_id_seq'::regclass);


--
-- Name: payment_methods id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_methods ALTER COLUMN id SET DEFAULT nextval('public.payment_methods_id_seq'::regclass);


--
-- Name: payments id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments ALTER COLUMN id SET DEFAULT nextval('public.payments_id_seq'::regclass);


--
-- Name: platform_settings id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_settings ALTER COLUMN id SET DEFAULT nextval('public.platform_settings_id_seq'::regclass);


--
-- Name: policies id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policies ALTER COLUMN id SET DEFAULT nextval('public.policies_id_seq'::regclass);


--
-- Name: policy_acknowledgements id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements ALTER COLUMN id SET DEFAULT nextval('public.policy_acknowledgements_id_seq'::regclass);


--
-- Name: policy_versions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_versions ALTER COLUMN id SET DEFAULT nextval('public.policy_versions_id_seq'::regclass);


--
-- Name: properties id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.properties ALTER COLUMN id SET DEFAULT nextval('public.properties_id_seq'::regclass);


--
-- Name: property_admins id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_admins ALTER COLUMN id SET DEFAULT nextval('public.property_admins_id_seq'::regclass);


--
-- Name: resident_profiles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resident_profiles ALTER COLUMN id SET DEFAULT nextval('public.resident_profiles_id_seq'::regclass);


--
-- Name: solid_queue_batch_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_batch_executions_id_seq'::regclass);


--
-- Name: solid_queue_batches id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batches ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_batches_id_seq'::regclass);


--
-- Name: solid_queue_blocked_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_blocked_executions_id_seq'::regclass);


--
-- Name: solid_queue_claimed_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_claimed_executions_id_seq'::regclass);


--
-- Name: solid_queue_failed_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_failed_executions_id_seq'::regclass);


--
-- Name: solid_queue_jobs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_jobs ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_jobs_id_seq'::regclass);


--
-- Name: solid_queue_pauses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_pauses ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_pauses_id_seq'::regclass);


--
-- Name: solid_queue_processes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_processes ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_processes_id_seq'::regclass);


--
-- Name: solid_queue_ready_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_ready_executions_id_seq'::regclass);


--
-- Name: solid_queue_recurring_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_recurring_executions_id_seq'::regclass);


--
-- Name: solid_queue_recurring_tasks id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_tasks ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_recurring_tasks_id_seq'::regclass);


--
-- Name: solid_queue_scheduled_executions id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_scheduled_executions_id_seq'::regclass);


--
-- Name: solid_queue_semaphores id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_semaphores ALTER COLUMN id SET DEFAULT nextval('public.solid_queue_semaphores_id_seq'::regclass);


--
-- Name: units id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.units ALTER COLUMN id SET DEFAULT nextval('public.units_id_seq'::regclass);


--
-- Name: users id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- Name: active_storage_attachments active_storage_attachments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT active_storage_attachments_pkey PRIMARY KEY (id);


--
-- Name: active_storage_blobs active_storage_blobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_blobs
    ADD CONSTRAINT active_storage_blobs_pkey PRIMARY KEY (id);


--
-- Name: active_storage_variant_records active_storage_variant_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT active_storage_variant_records_pkey PRIMARY KEY (id);


--
-- Name: ai_usage_records ai_usage_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_records
    ADD CONSTRAINT ai_usage_records_pkey PRIMARY KEY (id);


--
-- Name: ar_internal_metadata ar_internal_metadata_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ar_internal_metadata
    ADD CONSTRAINT ar_internal_metadata_pkey PRIMARY KEY (key);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: billing_adjustments billing_adjustments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_adjustments
    ADD CONSTRAINT billing_adjustments_pkey PRIMARY KEY (id);


--
-- Name: billing_items billing_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_items
    ADD CONSTRAINT billing_items_pkey PRIMARY KEY (id);


--
-- Name: billings billings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings
    ADD CONSTRAINT billings_pkey PRIMARY KEY (id);


--
-- Name: buildings buildings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.buildings
    ADD CONSTRAINT buildings_pkey PRIMARY KEY (id);


--
-- Name: curated_knowledge_entries curated_knowledge_entries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.curated_knowledge_entries
    ADD CONSTRAINT curated_knowledge_entries_pkey PRIMARY KEY (id);


--
-- Name: document_requests document_requests_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT document_requests_pkey PRIMARY KEY (id);


--
-- Name: document_requirements document_requirements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requirements
    ADD CONSTRAINT document_requirements_pkey PRIMARY KEY (id);


--
-- Name: document_reviews document_reviews_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_reviews
    ADD CONSTRAINT document_reviews_pkey PRIMARY KEY (id);


--
-- Name: document_submissions document_submissions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_submissions
    ADD CONSTRAINT document_submissions_pkey PRIMARY KEY (id);


--
-- Name: family_members family_members_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.family_members
    ADD CONSTRAINT family_members_pkey PRIMARY KEY (id);


--
-- Name: invitations invitations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT invitations_pkey PRIMARY KEY (id);


--
-- Name: notification_preferences notification_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT notification_preferences_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: occupancies occupancies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT occupancies_pkey PRIMARY KEY (id);


--
-- Name: payment_allocations payment_allocations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT payment_allocations_pkey PRIMARY KEY (id);


--
-- Name: payment_methods payment_methods_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_methods
    ADD CONSTRAINT payment_methods_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: platform_settings platform_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_settings
    ADD CONSTRAINT platform_settings_pkey PRIMARY KEY (id);


--
-- Name: policies policies_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT policies_pkey PRIMARY KEY (id);


--
-- Name: policy_acknowledgements policy_acknowledgements_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT policy_acknowledgements_pkey PRIMARY KEY (id);


--
-- Name: policy_versions policy_versions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_versions
    ADD CONSTRAINT policy_versions_pkey PRIMARY KEY (id);


--
-- Name: properties properties_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.properties
    ADD CONSTRAINT properties_pkey PRIMARY KEY (id);


--
-- Name: property_admins property_admins_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_admins
    ADD CONSTRAINT property_admins_pkey PRIMARY KEY (id);


--
-- Name: resident_profiles resident_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resident_profiles
    ADD CONSTRAINT resident_profiles_pkey PRIMARY KEY (id);


--
-- Name: schema_migrations schema_migrations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.schema_migrations
    ADD CONSTRAINT schema_migrations_pkey PRIMARY KEY (version);


--
-- Name: solid_queue_batch_executions solid_queue_batch_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT solid_queue_batch_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_batches solid_queue_batches_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batches
    ADD CONSTRAINT solid_queue_batches_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_blocked_executions solid_queue_blocked_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions
    ADD CONSTRAINT solid_queue_blocked_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_claimed_executions solid_queue_claimed_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions
    ADD CONSTRAINT solid_queue_claimed_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_failed_executions solid_queue_failed_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions
    ADD CONSTRAINT solid_queue_failed_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_jobs solid_queue_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_jobs
    ADD CONSTRAINT solid_queue_jobs_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_pauses solid_queue_pauses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_pauses
    ADD CONSTRAINT solid_queue_pauses_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_processes solid_queue_processes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_processes
    ADD CONSTRAINT solid_queue_processes_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_ready_executions solid_queue_ready_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions
    ADD CONSTRAINT solid_queue_ready_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_recurring_executions solid_queue_recurring_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions
    ADD CONSTRAINT solid_queue_recurring_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_recurring_tasks solid_queue_recurring_tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_tasks
    ADD CONSTRAINT solid_queue_recurring_tasks_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_scheduled_executions solid_queue_scheduled_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions
    ADD CONSTRAINT solid_queue_scheduled_executions_pkey PRIMARY KEY (id);


--
-- Name: solid_queue_semaphores solid_queue_semaphores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_semaphores
    ADD CONSTRAINT solid_queue_semaphores_pkey PRIMARY KEY (id);


--
-- Name: units units_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.units
    ADD CONSTRAINT units_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: index_active_property_admins_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_property_admins_unique ON public.property_admins USING btree (property_id, user_id) WHERE (active = true);


--
-- Name: index_active_storage_attachments_on_blob_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_active_storage_attachments_on_blob_id ON public.active_storage_attachments USING btree (blob_id);


--
-- Name: index_active_storage_attachments_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_attachments_uniqueness ON public.active_storage_attachments USING btree (record_type, record_id, name, blob_id);


--
-- Name: index_active_storage_blobs_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_blobs_on_key ON public.active_storage_blobs USING btree (key);


--
-- Name: index_active_storage_variant_records_uniqueness; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_active_storage_variant_records_uniqueness ON public.active_storage_variant_records USING btree (blob_id, variation_digest);


--
-- Name: index_ai_usage_records_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ai_usage_records_on_property_id ON public.ai_usage_records USING btree (property_id);


--
-- Name: index_ai_usage_records_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ai_usage_records_on_user_id ON public.ai_usage_records USING btree (user_id);


--
-- Name: index_ai_usage_records_on_user_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_ai_usage_records_on_user_id_and_created_at ON public.ai_usage_records USING btree (user_id, created_at);


--
-- Name: index_audit_logs_on_action; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_action ON public.audit_logs USING btree (action);


--
-- Name: index_audit_logs_on_actor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_actor_id ON public.audit_logs USING btree (actor_id);


--
-- Name: index_audit_logs_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_property_id ON public.audit_logs USING btree (property_id);


--
-- Name: index_audit_logs_on_property_id_and_created_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_property_id_and_created_at ON public.audit_logs USING btree (property_id, created_at);


--
-- Name: index_audit_logs_on_resource_type_and_resource_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_audit_logs_on_resource_type_and_resource_id ON public.audit_logs USING btree (resource_type, resource_id);


--
-- Name: index_billing_adjustments_on_billing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_adjustments_on_billing_id ON public.billing_adjustments USING btree (billing_id);


--
-- Name: index_billing_adjustments_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_adjustments_on_created_by_id ON public.billing_adjustments USING btree (created_by_id);


--
-- Name: index_billing_adjustments_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_adjustments_on_property_id ON public.billing_adjustments USING btree (property_id);


--
-- Name: index_billing_items_on_billing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_items_on_billing_id ON public.billing_items USING btree (billing_id);


--
-- Name: index_billing_items_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billing_items_on_property_id ON public.billing_items USING btree (property_id);


--
-- Name: index_billings_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billings_on_created_by_id ON public.billings USING btree (created_by_id);


--
-- Name: index_billings_on_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billings_on_occupancy_id ON public.billings USING btree (occupancy_id);


--
-- Name: index_billings_on_primary_resident_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billings_on_primary_resident_id ON public.billings USING btree (primary_resident_id);


--
-- Name: index_billings_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billings_on_property_id ON public.billings USING btree (property_id);


--
-- Name: index_billings_on_property_id_and_bill_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_billings_on_property_id_and_bill_number ON public.billings USING btree (property_id, bill_number);


--
-- Name: index_billings_on_property_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_billings_on_property_id_and_status ON public.billings USING btree (property_id, status);


--
-- Name: index_buildings_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_buildings_on_property_id ON public.buildings USING btree (property_id);


--
-- Name: index_buildings_on_property_id_and_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_buildings_on_property_id_and_name ON public.buildings USING btree (property_id, name);


--
-- Name: index_curated_knowledge_entries_on_slug; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_curated_knowledge_entries_on_slug ON public.curated_knowledge_entries USING btree (slug);


--
-- Name: index_doc_requests_unique_target; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_doc_requests_unique_target ON public.document_requests USING btree (document_requirement_id, occupancy_id, target_type, COALESCE(target_user_id, (0)::bigint), COALESCE(target_family_member_id, (0)::bigint));


--
-- Name: index_doc_submissions_version_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_doc_submissions_version_unique ON public.document_submissions USING btree (document_request_id, version_number);


--
-- Name: index_document_requests_on_document_requirement_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requests_on_document_requirement_id ON public.document_requests USING btree (document_requirement_id);


--
-- Name: index_document_requests_on_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requests_on_occupancy_id ON public.document_requests USING btree (occupancy_id);


--
-- Name: index_document_requests_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requests_on_property_id ON public.document_requests USING btree (property_id);


--
-- Name: index_document_requests_on_target_family_member_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requests_on_target_family_member_id ON public.document_requests USING btree (target_family_member_id);


--
-- Name: index_document_requests_on_target_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requests_on_target_user_id ON public.document_requests USING btree (target_user_id);


--
-- Name: index_document_requirements_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requirements_on_created_by_id ON public.document_requirements USING btree (created_by_id);


--
-- Name: index_document_requirements_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_requirements_on_property_id ON public.document_requirements USING btree (property_id);


--
-- Name: index_document_reviews_on_document_submission_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_reviews_on_document_submission_id ON public.document_reviews USING btree (document_submission_id);


--
-- Name: index_document_reviews_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_reviews_on_property_id ON public.document_reviews USING btree (property_id);


--
-- Name: index_document_reviews_on_reviewer_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_reviews_on_reviewer_id ON public.document_reviews USING btree (reviewer_id);


--
-- Name: index_document_submissions_on_document_request_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_submissions_on_document_request_id ON public.document_submissions USING btree (document_request_id);


--
-- Name: index_document_submissions_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_submissions_on_property_id ON public.document_submissions USING btree (property_id);


--
-- Name: index_document_submissions_on_uploaded_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_document_submissions_on_uploaded_by_id ON public.document_submissions USING btree (uploaded_by_id);


--
-- Name: index_family_members_on_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_family_members_on_occupancy_id ON public.family_members USING btree (occupancy_id);


--
-- Name: index_family_members_on_primary_resident_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_family_members_on_primary_resident_id ON public.family_members USING btree (primary_resident_id);


--
-- Name: index_family_members_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_family_members_on_property_id ON public.family_members USING btree (property_id);


--
-- Name: index_family_members_on_property_id_and_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_family_members_on_property_id_and_occupancy_id ON public.family_members USING btree (property_id, occupancy_id);


--
-- Name: index_invitations_on_invited_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invitations_on_invited_by_id ON public.invitations USING btree (invited_by_id);


--
-- Name: index_invitations_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invitations_on_property_id ON public.invitations USING btree (property_id);


--
-- Name: index_invitations_on_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_invitations_on_token_digest ON public.invitations USING btree (token_digest);


--
-- Name: index_invitations_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_invitations_on_user_id ON public.invitations USING btree (user_id);


--
-- Name: index_notification_preferences_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notification_preferences_on_user_id ON public.notification_preferences USING btree (user_id);


--
-- Name: index_notification_preferences_on_user_id_and_event_type; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_notification_preferences_on_user_id_and_event_type ON public.notification_preferences USING btree (user_id, event_type);


--
-- Name: index_notifications_on_idempotency_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_notifications_on_idempotency_key ON public.notifications USING btree (idempotency_key) WHERE (idempotency_key IS NOT NULL);


--
-- Name: index_notifications_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_property_id ON public.notifications USING btree (property_id);


--
-- Name: index_notifications_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_user_id ON public.notifications USING btree (user_id);


--
-- Name: index_notifications_on_user_id_and_read_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_notifications_on_user_id_and_read_at ON public.notifications USING btree (user_id, read_at);


--
-- Name: index_occupancies_on_closed_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_closed_by_id ON public.occupancies USING btree (closed_by_id);


--
-- Name: index_occupancies_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_created_by_id ON public.occupancies USING btree (created_by_id);


--
-- Name: index_occupancies_on_primary_resident_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_primary_resident_id ON public.occupancies USING btree (primary_resident_id);


--
-- Name: index_occupancies_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_property_id ON public.occupancies USING btree (property_id);


--
-- Name: index_occupancies_on_property_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_property_id_and_status ON public.occupancies USING btree (property_id, status);


--
-- Name: index_occupancies_on_transferred_from_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_transferred_from_occupancy_id ON public.occupancies USING btree (transferred_from_occupancy_id);


--
-- Name: index_occupancies_on_unit_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_occupancies_on_unit_id ON public.occupancies USING btree (unit_id);


--
-- Name: index_occupancies_one_active_per_unit; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_occupancies_one_active_per_unit ON public.occupancies USING btree (unit_id) WHERE ((status)::text = 'active'::text);


--
-- Name: index_payment_allocations_on_allocated_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_allocated_by_id ON public.payment_allocations USING btree (allocated_by_id);


--
-- Name: index_payment_allocations_on_billing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_billing_id ON public.payment_allocations USING btree (billing_id);


--
-- Name: index_payment_allocations_on_payment_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_payment_id ON public.payment_allocations USING btree (payment_id);


--
-- Name: index_payment_allocations_on_payment_id_and_billing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_payment_allocations_on_payment_id_and_billing_id ON public.payment_allocations USING btree (payment_id, billing_id);


--
-- Name: index_payment_allocations_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_allocations_on_property_id ON public.payment_allocations USING btree (property_id);


--
-- Name: index_payment_methods_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payment_methods_on_property_id ON public.payment_methods USING btree (property_id);


--
-- Name: index_payments_on_billing_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_billing_id ON public.payments USING btree (billing_id);


--
-- Name: index_payments_on_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_occupancy_id ON public.payments USING btree (occupancy_id);


--
-- Name: index_payments_on_payment_method_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_payment_method_id ON public.payments USING btree (payment_method_id);


--
-- Name: index_payments_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_property_id ON public.payments USING btree (property_id);


--
-- Name: index_payments_on_property_id_and_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_property_id_and_status ON public.payments USING btree (property_id, status);


--
-- Name: index_payments_on_rejected_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_rejected_by_id ON public.payments USING btree (rejected_by_id);


--
-- Name: index_payments_on_submitted_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_submitted_by_id ON public.payments USING btree (submitted_by_id);


--
-- Name: index_payments_on_verified_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_payments_on_verified_by_id ON public.payments USING btree (verified_by_id);


--
-- Name: index_platform_settings_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_platform_settings_on_key ON public.platform_settings USING btree (key);


--
-- Name: index_platform_settings_on_updated_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_platform_settings_on_updated_by_id ON public.platform_settings USING btree (updated_by_id);


--
-- Name: index_policies_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policies_on_created_by_id ON public.policies USING btree (created_by_id);


--
-- Name: index_policies_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policies_on_property_id ON public.policies USING btree (property_id);


--
-- Name: index_policy_acknowledgements_on_occupancy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_acknowledgements_on_occupancy_id ON public.policy_acknowledgements USING btree (occupancy_id);


--
-- Name: index_policy_acknowledgements_on_policy_version_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_acknowledgements_on_policy_version_id ON public.policy_acknowledgements USING btree (policy_version_id);


--
-- Name: index_policy_acknowledgements_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_acknowledgements_on_property_id ON public.policy_acknowledgements USING btree (property_id);


--
-- Name: index_policy_acknowledgements_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_acknowledgements_on_user_id ON public.policy_acknowledgements USING btree (user_id);


--
-- Name: index_policy_acks_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_policy_acks_unique ON public.policy_acknowledgements USING btree (policy_version_id, occupancy_id, user_id);


--
-- Name: index_policy_versions_on_policy_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_versions_on_policy_id ON public.policy_versions USING btree (policy_id);


--
-- Name: index_policy_versions_on_policy_id_and_version_number; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_policy_versions_on_policy_id_and_version_number ON public.policy_versions USING btree (policy_id, version_number);


--
-- Name: index_policy_versions_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_versions_on_property_id ON public.policy_versions USING btree (property_id);


--
-- Name: index_policy_versions_on_published_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_policy_versions_on_published_by_id ON public.policy_versions USING btree (published_by_id);


--
-- Name: index_properties_on_code; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_properties_on_code ON public.properties USING btree (code);


--
-- Name: index_properties_on_created_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_properties_on_created_by_id ON public.properties USING btree (created_by_id);


--
-- Name: index_property_admins_on_assigned_by_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_property_admins_on_assigned_by_id ON public.property_admins USING btree (assigned_by_id);


--
-- Name: index_property_admins_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_property_admins_on_property_id ON public.property_admins USING btree (property_id);


--
-- Name: index_property_admins_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_property_admins_on_user_id ON public.property_admins USING btree (user_id);


--
-- Name: index_resident_profiles_on_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_resident_profiles_on_user_id ON public.resident_profiles USING btree (user_id);


--
-- Name: index_solid_queue_batch_executions_on_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_batch_executions_on_batch_id ON public.solid_queue_batch_executions USING btree (batch_id);


--
-- Name: index_solid_queue_batch_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_batch_executions_on_job_id ON public.solid_queue_batch_executions USING btree (job_id);


--
-- Name: index_solid_queue_batches_on_active_job_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_batches_on_active_job_batch_id ON public.solid_queue_batches USING btree (active_job_batch_id);


--
-- Name: index_solid_queue_batches_on_finished_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_batches_on_finished_at ON public.solid_queue_batches USING btree (finished_at);


--
-- Name: index_solid_queue_blocked_executions_for_maintenance; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_blocked_executions_for_maintenance ON public.solid_queue_blocked_executions USING btree (expires_at, concurrency_key);


--
-- Name: index_solid_queue_blocked_executions_for_release; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_blocked_executions_for_release ON public.solid_queue_blocked_executions USING btree (concurrency_key, priority, job_id);


--
-- Name: index_solid_queue_blocked_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_blocked_executions_on_job_id ON public.solid_queue_blocked_executions USING btree (job_id);


--
-- Name: index_solid_queue_claimed_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_claimed_executions_on_job_id ON public.solid_queue_claimed_executions USING btree (job_id);


--
-- Name: index_solid_queue_claimed_executions_on_process_id_and_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_claimed_executions_on_process_id_and_job_id ON public.solid_queue_claimed_executions USING btree (process_id, job_id);


--
-- Name: index_solid_queue_dispatch_all; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_dispatch_all ON public.solid_queue_scheduled_executions USING btree (scheduled_at, priority, job_id);


--
-- Name: index_solid_queue_failed_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_failed_executions_on_job_id ON public.solid_queue_failed_executions USING btree (job_id);


--
-- Name: index_solid_queue_jobs_for_alerting; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_for_alerting ON public.solid_queue_jobs USING btree (scheduled_at, finished_at);


--
-- Name: index_solid_queue_jobs_for_filtering; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_for_filtering ON public.solid_queue_jobs USING btree (queue_name, finished_at);


--
-- Name: index_solid_queue_jobs_on_active_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_active_job_id ON public.solid_queue_jobs USING btree (active_job_id);


--
-- Name: index_solid_queue_jobs_on_batch_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_batch_id ON public.solid_queue_jobs USING btree (batch_id);


--
-- Name: index_solid_queue_jobs_on_class_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_class_name ON public.solid_queue_jobs USING btree (class_name);


--
-- Name: index_solid_queue_jobs_on_finished_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_jobs_on_finished_at ON public.solid_queue_jobs USING btree (finished_at);


--
-- Name: index_solid_queue_pauses_on_queue_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_pauses_on_queue_name ON public.solid_queue_pauses USING btree (queue_name);


--
-- Name: index_solid_queue_poll_all; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_poll_all ON public.solid_queue_ready_executions USING btree (priority, job_id);


--
-- Name: index_solid_queue_poll_by_queue; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_poll_by_queue ON public.solid_queue_ready_executions USING btree (queue_name, priority, job_id);


--
-- Name: index_solid_queue_processes_on_last_heartbeat_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_processes_on_last_heartbeat_at ON public.solid_queue_processes USING btree (last_heartbeat_at);


--
-- Name: index_solid_queue_processes_on_name_and_supervisor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_processes_on_name_and_supervisor_id ON public.solid_queue_processes USING btree (name, supervisor_id);


--
-- Name: index_solid_queue_processes_on_supervisor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_processes_on_supervisor_id ON public.solid_queue_processes USING btree (supervisor_id);


--
-- Name: index_solid_queue_ready_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_ready_executions_on_job_id ON public.solid_queue_ready_executions USING btree (job_id);


--
-- Name: index_solid_queue_recurring_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_executions_on_job_id ON public.solid_queue_recurring_executions USING btree (job_id);


--
-- Name: index_solid_queue_recurring_executions_on_task_key_and_run_at; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_executions_on_task_key_and_run_at ON public.solid_queue_recurring_executions USING btree (task_key, run_at);


--
-- Name: index_solid_queue_recurring_tasks_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_recurring_tasks_on_key ON public.solid_queue_recurring_tasks USING btree (key);


--
-- Name: index_solid_queue_recurring_tasks_on_static; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_recurring_tasks_on_static ON public.solid_queue_recurring_tasks USING btree (static);


--
-- Name: index_solid_queue_scheduled_executions_on_job_id; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_scheduled_executions_on_job_id ON public.solid_queue_scheduled_executions USING btree (job_id);


--
-- Name: index_solid_queue_semaphores_on_expires_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_semaphores_on_expires_at ON public.solid_queue_semaphores USING btree (expires_at);


--
-- Name: index_solid_queue_semaphores_on_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_solid_queue_semaphores_on_key ON public.solid_queue_semaphores USING btree (key);


--
-- Name: index_solid_queue_semaphores_on_key_and_value; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_solid_queue_semaphores_on_key_and_value ON public.solid_queue_semaphores USING btree (key, value);


--
-- Name: index_units_on_building_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_units_on_building_id ON public.units USING btree (building_id);


--
-- Name: index_units_on_property_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX index_units_on_property_id ON public.units USING btree (property_id);


--
-- Name: index_units_unique_number_in_scope; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_units_unique_number_in_scope ON public.units USING btree (property_id, COALESCE(building_id, (0)::bigint), unit_number);


--
-- Name: index_users_on_lower_email; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_lower_email ON public.users USING btree (lower((email)::text));


--
-- Name: index_users_on_password_reset_token_digest; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX index_users_on_password_reset_token_digest ON public.users USING btree (password_reset_token_digest) WHERE (password_reset_token_digest IS NOT NULL);


--
-- Name: billings fk_rails_03463ff770; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings
    ADD CONSTRAINT fk_rails_03463ff770 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: document_reviews fk_rails_082490a441; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_reviews
    ADD CONSTRAINT fk_rails_082490a441 FOREIGN KEY (document_submission_id) REFERENCES public.document_submissions(id);


--
-- Name: document_requests fk_rails_088abde02b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT fk_rails_088abde02b FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: notifications fk_rails_0968142939; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_rails_0968142939 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: document_submissions fk_rails_0c43e48fc6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_submissions
    ADD CONSTRAINT fk_rails_0c43e48fc6 FOREIGN KEY (uploaded_by_id) REFERENCES public.users(id);


--
-- Name: resident_profiles fk_rails_0d35866816; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.resident_profiles
    ADD CONSTRAINT fk_rails_0d35866816 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: payments fk_rails_0e257f9205; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_0e257f9205 FOREIGN KEY (occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: payment_allocations fk_rails_0e64633f05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_0e64633f05 FOREIGN KEY (billing_id) REFERENCES public.billings(id);


--
-- Name: occupancies fk_rails_128b0e0ac5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_128b0e0ac5 FOREIGN KEY (primary_resident_id) REFERENCES public.users(id);


--
-- Name: payments fk_rails_1c17e24e5c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_1c17e24e5c FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: billings fk_rails_1d55210334; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings
    ADD CONSTRAINT fk_rails_1d55210334 FOREIGN KEY (occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: policies fk_rails_1ea5394fc0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT fk_rails_1ea5394fc0 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: buildings fk_rails_27d926a745; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.buildings
    ADD CONSTRAINT fk_rails_27d926a745 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: ai_usage_records fk_rails_2ac144901a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_records
    ADD CONSTRAINT fk_rails_2ac144901a FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: audit_logs fk_rails_2c3f85fdd5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_rails_2c3f85fdd5 FOREIGN KEY (actor_id) REFERENCES public.users(id);


--
-- Name: billing_adjustments fk_rails_2f758b56a8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_adjustments
    ADD CONSTRAINT fk_rails_2f758b56a8 FOREIGN KEY (billing_id) REFERENCES public.billings(id);


--
-- Name: solid_queue_recurring_executions fk_rails_318a5533ed; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_recurring_executions
    ADD CONSTRAINT fk_rails_318a5533ed FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: policy_acknowledgements fk_rails_39a84fa301; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fk_rails_39a84fa301 FOREIGN KEY (occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: solid_queue_failed_executions fk_rails_39bbc7a631; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_failed_executions
    ADD CONSTRAINT fk_rails_39bbc7a631 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: property_admins fk_rails_3ce4abebfa; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_admins
    ADD CONSTRAINT fk_rails_3ce4abebfa FOREIGN KEY (assigned_by_id) REFERENCES public.users(id);


--
-- Name: properties fk_rails_407c7bf487; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.properties
    ADD CONSTRAINT fk_rails_407c7bf487 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: family_members fk_rails_4160ca92ea; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.family_members
    ADD CONSTRAINT fk_rails_4160ca92ea FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: policy_versions fk_rails_49c125a98d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_versions
    ADD CONSTRAINT fk_rails_49c125a98d FOREIGN KEY (policy_id) REFERENCES public.policies(id);


--
-- Name: solid_queue_blocked_executions fk_rails_4cd34e2228; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_blocked_executions
    ADD CONSTRAINT fk_rails_4cd34e2228 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: policies fk_rails_53344d143c; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT fk_rails_53344d143c FOREIGN KEY (current_version_id) REFERENCES public.policy_versions(id);


--
-- Name: occupancies fk_rails_54ec11e1c2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_54ec11e1c2 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: payments fk_rails_5592a2ec67; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_5592a2ec67 FOREIGN KEY (verified_by_id) REFERENCES public.users(id);


--
-- Name: units fk_rails_5850136a38; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.units
    ADD CONSTRAINT fk_rails_5850136a38 FOREIGN KEY (building_id) REFERENCES public.buildings(id);


--
-- Name: family_members fk_rails_59c5b18da7; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.family_members
    ADD CONSTRAINT fk_rails_59c5b18da7 FOREIGN KEY (occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: policy_versions fk_rails_671e1c810f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_versions
    ADD CONSTRAINT fk_rails_671e1c810f FOREIGN KEY (published_by_id) REFERENCES public.users(id);


--
-- Name: document_requirements fk_rails_68262426de; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requirements
    ADD CONSTRAINT fk_rails_68262426de FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: payments fk_rails_6bb4e88366; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_6bb4e88366 FOREIGN KEY (submitted_by_id) REFERENCES public.users(id);


--
-- Name: document_submissions fk_rails_6f51e4c641; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_submissions
    ADD CONSTRAINT fk_rails_6f51e4c641 FOREIGN KEY (document_request_id) REFERENCES public.document_requests(id);


--
-- Name: payment_methods fk_rails_758431c865; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_methods
    ADD CONSTRAINT fk_rails_758431c865 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: ai_usage_records fk_rails_76191f0e88; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_usage_records
    ADD CONSTRAINT fk_rails_76191f0e88 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: billings fk_rails_76f804f1f2; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings
    ADD CONSTRAINT fk_rails_76f804f1f2 FOREIGN KEY (primary_resident_id) REFERENCES public.users(id);


--
-- Name: audit_logs fk_rails_7a8cde0db6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT fk_rails_7a8cde0db6 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: solid_queue_batch_executions fk_rails_7c5e073422; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT fk_rails_7c5e073422 FOREIGN KEY (batch_id) REFERENCES public.solid_queue_batches(id) ON DELETE CASCADE;


--
-- Name: property_admins fk_rails_7d801b9b79; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_admins
    ADD CONSTRAINT fk_rails_7d801b9b79 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: policy_versions fk_rails_7dd4b45ccb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_versions
    ADD CONSTRAINT fk_rails_7dd4b45ccb FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: invitations fk_rails_7eae413fe6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT fk_rails_7eae413fe6 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: billing_items fk_rails_8022571267; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_items
    ADD CONSTRAINT fk_rails_8022571267 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: billings fk_rails_816046648a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billings
    ADD CONSTRAINT fk_rails_816046648a FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: solid_queue_ready_executions fk_rails_81fcbd66af; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_ready_executions
    ADD CONSTRAINT fk_rails_81fcbd66af FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: family_members fk_rails_8289991117; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.family_members
    ADD CONSTRAINT fk_rails_8289991117 FOREIGN KEY (primary_resident_id) REFERENCES public.users(id);


--
-- Name: payments fk_rails_837047548b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_837047548b FOREIGN KEY (billing_id) REFERENCES public.billings(id);


--
-- Name: invitations fk_rails_858c30da18; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT fk_rails_858c30da18 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: platform_settings fk_rails_860427f8d6; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.platform_settings
    ADD CONSTRAINT fk_rails_860427f8d6 FOREIGN KEY (updated_by_id) REFERENCES public.users(id);


--
-- Name: document_requirements fk_rails_8d57dc3081; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requirements
    ADD CONSTRAINT fk_rails_8d57dc3081 FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: policy_acknowledgements fk_rails_8d93d6efe8; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fk_rails_8d93d6efe8 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: occupancies fk_rails_8f80f86688; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_8f80f86688 FOREIGN KEY (transferred_from_occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: property_admins fk_rails_9227b19d29; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.property_admins
    ADD CONSTRAINT fk_rails_9227b19d29 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: notification_preferences fk_rails_9503aade25; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_preferences
    ADD CONSTRAINT fk_rails_9503aade25 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: occupancies fk_rails_950e50f16e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_950e50f16e FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: policy_acknowledgements fk_rails_960d971d0b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fk_rails_960d971d0b FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: active_storage_variant_records fk_rails_993965df05; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_variant_records
    ADD CONSTRAINT fk_rails_993965df05 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: payment_allocations fk_rails_9ced1ae768; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_9ced1ae768 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: solid_queue_claimed_executions fk_rails_9cfe4d4944; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_claimed_executions
    ADD CONSTRAINT fk_rails_9cfe4d4944 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: payment_allocations fk_rails_9cffabb165; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_9cffabb165 FOREIGN KEY (allocated_by_id) REFERENCES public.users(id);


--
-- Name: document_reviews fk_rails_a4bb93be21; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_reviews
    ADD CONSTRAINT fk_rails_a4bb93be21 FOREIGN KEY (reviewer_id) REFERENCES public.users(id);


--
-- Name: policy_acknowledgements fk_rails_a9856e1631; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policy_acknowledgements
    ADD CONSTRAINT fk_rails_a9856e1631 FOREIGN KEY (policy_version_id) REFERENCES public.policy_versions(id);


--
-- Name: notifications fk_rails_b080fb4855; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT fk_rails_b080fb4855 FOREIGN KEY (user_id) REFERENCES public.users(id);


--
-- Name: occupancies fk_rails_b2b164156e; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_b2b164156e FOREIGN KEY (closed_by_id) REFERENCES public.users(id);


--
-- Name: document_requests fk_rails_bbde7b579b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT fk_rails_bbde7b579b FOREIGN KEY (target_user_id) REFERENCES public.users(id);


--
-- Name: solid_queue_batch_executions fk_rails_bc9f981155; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_batch_executions
    ADD CONSTRAINT fk_rails_bc9f981155 FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: document_requests fk_rails_bdded7f198; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT fk_rails_bdded7f198 FOREIGN KEY (occupancy_id) REFERENCES public.occupancies(id);


--
-- Name: billing_adjustments fk_rails_c09ed221bb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_adjustments
    ADD CONSTRAINT fk_rails_c09ed221bb FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: active_storage_attachments fk_rails_c3b3935057; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.active_storage_attachments
    ADD CONSTRAINT fk_rails_c3b3935057 FOREIGN KEY (blob_id) REFERENCES public.active_storage_blobs(id);


--
-- Name: solid_queue_scheduled_executions fk_rails_c4316f352d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.solid_queue_scheduled_executions
    ADD CONSTRAINT fk_rails_c4316f352d FOREIGN KEY (job_id) REFERENCES public.solid_queue_jobs(id) ON DELETE CASCADE;


--
-- Name: document_submissions fk_rails_c5c9d010c0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_submissions
    ADD CONSTRAINT fk_rails_c5c9d010c0 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: payments fk_rails_d384ec1ebf; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_d384ec1ebf FOREIGN KEY (payment_method_id) REFERENCES public.payment_methods(id);


--
-- Name: occupancies fk_rails_d403729a15; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.occupancies
    ADD CONSTRAINT fk_rails_d403729a15 FOREIGN KEY (unit_id) REFERENCES public.units(id);


--
-- Name: policies fk_rails_d459d5548d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT fk_rails_d459d5548d FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: invitations fk_rails_d799c974a1; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.invitations
    ADD CONSTRAINT fk_rails_d799c974a1 FOREIGN KEY (invited_by_id) REFERENCES public.users(id);


--
-- Name: units fk_rails_d7df365ccb; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.units
    ADD CONSTRAINT fk_rails_d7df365ccb FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: document_reviews fk_rails_d8ac23f089; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_reviews
    ADD CONSTRAINT fk_rails_d8ac23f089 FOREIGN KEY (property_id) REFERENCES public.properties(id);


--
-- Name: document_requests fk_rails_e222b4ae83; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT fk_rails_e222b4ae83 FOREIGN KEY (target_family_member_id) REFERENCES public.family_members(id);


--
-- Name: billing_items fk_rails_e41b35a10a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_items
    ADD CONSTRAINT fk_rails_e41b35a10a FOREIGN KEY (billing_id) REFERENCES public.billings(id);


--
-- Name: document_requests fk_rails_eb046ccf52; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.document_requests
    ADD CONSTRAINT fk_rails_eb046ccf52 FOREIGN KEY (document_requirement_id) REFERENCES public.document_requirements(id);


--
-- Name: payments fk_rails_ee4ede07d3; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT fk_rails_ee4ede07d3 FOREIGN KEY (rejected_by_id) REFERENCES public.users(id);


--
-- Name: payment_allocations fk_rails_f28de73578; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.payment_allocations
    ADD CONSTRAINT fk_rails_f28de73578 FOREIGN KEY (payment_id) REFERENCES public.payments(id);


--
-- Name: billing_adjustments fk_rails_f5bb2e7f3b; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.billing_adjustments
    ADD CONSTRAINT fk_rails_f5bb2e7f3b FOREIGN KEY (created_by_id) REFERENCES public.users(id);


--
-- Name: billing_adjustments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.billing_adjustments ENABLE ROW LEVEL SECURITY;

--
-- Name: billing_items; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.billing_items ENABLE ROW LEVEL SECURITY;

--
-- Name: billings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.billings ENABLE ROW LEVEL SECURITY;

--
-- Name: buildings; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.buildings ENABLE ROW LEVEL SECURITY;

--
-- Name: document_requests; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.document_requests ENABLE ROW LEVEL SECURITY;

--
-- Name: document_requirements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.document_requirements ENABLE ROW LEVEL SECURITY;

--
-- Name: document_reviews; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.document_reviews ENABLE ROW LEVEL SECURITY;

--
-- Name: document_submissions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.document_submissions ENABLE ROW LEVEL SECURITY;

--
-- Name: family_members; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.family_members ENABLE ROW LEVEL SECURITY;

--
-- Name: occupancies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.occupancies ENABLE ROW LEVEL SECURITY;

--
-- Name: payment_allocations; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payment_allocations ENABLE ROW LEVEL SECURITY;

--
-- Name: payment_methods; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payment_methods ENABLE ROW LEVEL SECURITY;

--
-- Name: payments; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

--
-- Name: policies; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.policies ENABLE ROW LEVEL SECURITY;

--
-- Name: policy_acknowledgements; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.policy_acknowledgements ENABLE ROW LEVEL SECURITY;

--
-- Name: policy_versions; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.policy_versions ENABLE ROW LEVEL SECURITY;

--
-- Name: billing_adjustments tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.billing_adjustments USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: billing_items tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.billing_items USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: billings tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.billings USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: buildings tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.buildings USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: document_requests tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.document_requests USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: document_requirements tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.document_requirements USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: document_reviews tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.document_reviews USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: document_submissions tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.document_submissions USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: family_members tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.family_members USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: occupancies tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.occupancies USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: payment_allocations tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.payment_allocations USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: payment_methods tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.payment_methods USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: payments tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.payments USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: policies tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.policies USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: policy_acknowledgements tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.policy_acknowledgements USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: policy_versions tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.policy_versions USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: units tenant_isolation_policy; Type: POLICY; Schema: public; Owner: -
--

CREATE POLICY tenant_isolation_policy ON public.units USING (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint)))) WITH CHECK (((current_setting('app.rls_bypass'::text, true) = 'true'::text) OR (((NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint IS NOT NULL) AND (property_id = (NULLIF(current_setting('app.current_property_id'::text, true), ''::text))::bigint))));


--
-- Name: units; Type: ROW SECURITY; Schema: public; Owner: -
--

ALTER TABLE public.units ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

SET search_path TO "$user", public;

INSERT INTO "schema_migrations" (version) VALUES
('20261216121500'),
('20261216121400'),
('20261216121300'),
('20261216121200'),
('20261216121100'),
('20261216121000'),
('20261216120800'),
('20261216120721');

