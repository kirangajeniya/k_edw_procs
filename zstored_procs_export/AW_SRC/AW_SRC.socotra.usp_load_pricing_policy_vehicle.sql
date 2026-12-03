-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_pricing_policy_vehicle




CREATE PROCEDURE socotra.usp_load_pricing_policy_vehicle
AS 
/**	******************************
Authors: Neil & Punna
************************************************/
  
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50); 

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

	BEGIN TRY

SET NOCOUNT ON;
SET ANSI_WARNINGS ON;


IF OBJECT_ID('tempdb..#renewals', 'U') IS NOT NULL
    DROP TABLE #renewals;
IF OBJECT_ID('tempdb..#original_policy_endorsements', 'U') IS NOT NULL
    DROP TABLE #original_policy_endorsements;
IF OBJECT_ID('tempdb..#policies', 'U') IS NOT NULL
    DROP TABLE #policies;
IF OBJECT_ID('tempdb..#vehicles', 'U') IS NOT NULL
    DROP TABLE #vehicles;
IF OBJECT_ID('tempdb..#dupes', 'U') IS NOT NULL
    DROP TABLE #dupes;
IF OBJECT_ID('tempdb..#v_dupes', 'U') IS NOT NULL
    DROP TABLE #v_dupes;

CREATE TABLE [#original_policy_endorsements]
(
[policyLocator] [varchar](50) NULL,
	[modificationLocator] [varchar](50) NOT NULL,
	[policyCharacteristicsLocator] [varchar](50) NULL,
	[modificationNumber] [tinyint] NULL,
	[latest_endorsement] [bigint] NULL,
	[effective_endorsement_number] [bigint] NULL,
	[use_the_date] [datetime] NULL,
	[renewal_count] [int] NOT NULL,
	[renewal_date] [datetime] NULL,
	[renewal_effective_date] [datetime] NULL,
	[renewal_modificationNumber] [tinyint] NULL,
	[policy_quote_date] [datetime] NULL,
	[modificationName] [varchar](1000) NULL,
	[effectiveTimestamp] [datetime] NULL
);

CREATE CLUSTERED INDEX original_policy_endorsements_index_NCI
ON  #original_policy_endorsements (policyLocator,modificationLocator,latest_endorsement);

CREATE TABLE [#vehicles]
(
    [policy_id_ren_cnt] [VARCHAR](53) NOT NULL,
    [renewal_count] [INT] NOT NULL,
    [policy_id] [VARCHAR](50) NULL,
    [vehicle_id] [VARCHAR](50) NULL,
    [exposurename] [VARCHAR](1000) NULL,
    [veh_year] [VARCHAR](100) NULL,
    [veh_make] [VARCHAR](100) NULL,
    [veh_model] [VARCHAR](100) NULL,
    [veh_variant] [VARCHAR](100) NULL,
    [veh_desc] [VARCHAR](200) NULL,
    [nvic2] [VARCHAR](100) NULL,
    [veh_usage_1] [VARCHAR](100) NULL,
    [veh_address_1] [VARCHAR](500) NULL,
    [veh_address_2] [INT] NULL,
    [cover_type_1] [VARCHAR](100) NULL,
    [si_type_1] [VARCHAR](100) NULL,
    [sum_insured_1] [NUMERIC](10, 2) NULL,
    [excess_type_1] [VARCHAR](100) NULL,
    [excess_amt_1] [VARCHAR](100) NULL,
    [deductible] [VARCHAR](100) NULL,
    [ncb_level_1] [VARCHAR](100) NULL,
    [downtime] [VARCHAR](100) NULL,
    [downtimedeferment] [VARCHAR](100) NULL,
    [DowntimeIndemnityPeriod] [INT] NOT NULL,
    [DowntimeIndemnityRate] [INT] NOT NULL,
    [driver] [INT] NULL,
    [gg_highvalue] [NUMERIC](10, 2) NULL,
    [gg_kerbweight] [NUMERIC](10, 2) NULL,
    [gg_lowvalue] [NUMERIC](10, 2) NULL,
    [lattitude] [VARCHAR](50) NULL,
    [longitude] [VARCHAR](50) NULL,
    [MainDriverDob] [VARCHAR](100) NULL,
    [veh_class_1] [VARCHAR](100) NULL,
    [veh_radius_1] [VARCHAR](100) NULL,
    [vin] [VARCHAR](100) NULL,
    [veh_suburb_1] [VARCHAR](100) NULL,
    [veh_postcode_1] [VARCHAR](100) NULL,
    [veh_state_1] [VARCHAR](100) NULL,
    [veh_registration] [VARCHAR](100) NULL,
    [veh_notes] [VARCHAR](2000) NULL,
    [maindriver_yob_1] [INT] NULL,
    [vehicle_cnt] [INT] NULL,
    [mechanical_flag_1] [VARCHAR](1) NOT NULL,
    [registered_flag_1] [VARCHAR](1) NOT NULL,
    [rust_flag_1] [VARCHAR](1) NOT NULL,
    [hirecar_flag_1] [VARCHAR](1) NOT NULL,
    [disability_flag_1] [VARCHAR](1) NOT NULL,
    [CreatedTimestamp] [DATETIME] NULL,
    [commercial_premium_vehicle] [MONEY] NOT NULL,
    [technical_premium_vehicle] [MONEY] NOT NULL,
    [cancellation_flag] [VARCHAR](1) NOT NULL,
    [bankruptcy_flag] [VARCHAR](1) NOT NULL,
    [insolvency_flag] [VARCHAR](1) NOT NULL,
    [criminal_flag] [VARCHAR](1) NOT NULL,
    [civil_flag] [VARCHAR](1) NOT NULL,
    [other_flag] [VARCHAR](1) NOT NULL,
    [influence_flag] [VARCHAR](1) NOT NULL,
    [suspension_flag] [VARCHAR](1) NOT NULL,
    [driving_flag] [VARCHAR](1) NOT NULL,
    [declineinsurance_flag] [VARCHAR](1) NOT NULL,
    [civil_cnt] [INT] NOT NULL,
    [cancellation_cnt] [INT] NOT NULL,
    [bankruptcy_cnt] [INT] NOT NULL,
    [insolvency_cnt] [INT] NOT NULL,
    [criminal_cnt] [INT] NOT NULL,
    [other_cnt] [INT] NOT NULL,
    [influence_cnt] [VARCHAR](1) NOT NULL,
    [suspension_cnt] [INT] NOT NULL,
    [driving_cnt] [INT] NOT NULL,
    [declineinsurance_cnt] [INT] NOT NULL,
    [fileclaim_flag] [VARCHAR](1) NOT NULL,
    [fileclaim_cnt] [INT] NOT NULL,
    [fileclaim_amt] [MONEY] NOT NULL,
    [fileclaim_cnt_12] [INT] NOT NULL,
    [fileclaim_amt_12] [NUMERIC](38, 4) NOT NULL,
    [fileclaim_cnt_36] [INT] NOT NULL,
    [fileclaim_amt_36] [NUMERIC](38, 4) NOT NULL,
    [fileclaim_cnt_nws] [INT] NOT NULL,
    [fileclaim_amt_nws] [NUMERIC](38, 4) NOT NULL,
    [fileclaim_cnt_12_nws] [INT] NOT NULL,
    [fileclaim_amt_12_nws] [NUMERIC](38, 4) NOT NULL,
    [fileclaim_cnt_36_nws] [INT] NOT NULL,
    [fileclaim_amt_36_nws] [NUMERIC](38, 4) NOT NULL,
    [declineclaim_flag] [VARCHAR](1) NOT NULL,
    [declineclaim_cnt] [INT] NOT NULL,
    [declineclaim_amt] [MONEY] NOT NULL,
    [commercial_premium_policy] [INT] NULL,
    [technical_premium_policy] [INT] NULL,
    [vehicleId] [VARCHAR](50) NULL,
    [accessory_type_cnt] [INT] NULL,
    [accessory_type_flag_1] [VARCHAR](1) NULL,
    [accessory_type_1] [VARCHAR](1000) NULL,
    [accessory_type_2] [VARCHAR](1000) NULL,
    [accessory_type_3] [VARCHAR](1000) NULL,
    [accessory_type_4] [VARCHAR](1000) NULL,
    [accessory_type_5] [VARCHAR](1000) NULL,
    [accessory_type_6] [VARCHAR](1000) NULL,
    [accessory_type_7] [VARCHAR](1000) NULL,
    [accessory_type_8] [VARCHAR](1000) NULL,
    [accessory_type_9] [VARCHAR](1000) NULL,
    [accessory_type_10] [VARCHAR](1000) NULL,
    [accessory_type_11] [VARCHAR](1000) NULL,
    [accessory_type_12] [VARCHAR](1000) NULL,
    [accessory_type_13] [VARCHAR](1000) NULL,
    [accessory_type_14] [VARCHAR](1000) NULL,
    [accessory_type_15] [VARCHAR](1000) NULL,
    [accessory_type_16] [VARCHAR](1000) NULL,
    [accessory_type_17] [VARCHAR](1000) NULL,
    [accessory_si_1] [MONEY] NULL,
    [accessory_si_2] [MONEY] NULL,
    [accessory_si_3] [MONEY] NULL,
    [accessory_si_4] [MONEY] NULL,
    [accessory_si_5] [MONEY] NULL,
    [accessory_si_6] [MONEY] NULL,
    [accessory_si_7] [MONEY] NULL,
    [accessory_si_8] [MONEY] NULL,
    [accessory_si_9] [MONEY] NULL,
    [accessory_si_10] [MONEY] NULL,
    [accessory_si_11] [MONEY] NULL,
    [accessory_si_12] [MONEY] NULL,
    [accessory_si_13] [MONEY] NULL,
    [accessory_si_14] [MONEY] NULL,
    [accessory_si_15] [MONEY] NULL,
    [accessory_si_16] [MONEY] NULL,
    [accessory_si_17] [MONEY] NULL,
    [modification_type_cnt] [INT] NULL,
    [modification_type_flag_1] [VARCHAR](1) NULL,
    [modification_type_1] [VARCHAR](1000) NULL,
    [modification_type_2] [VARCHAR](1000) NULL,
    [modification_type_3] [VARCHAR](1000) NULL,
    [modification_type_4] [VARCHAR](1000) NULL,
    [modification_type_5] [VARCHAR](1000) NULL,
    [modification_type_6] [VARCHAR](1000) NULL,
    [modification_type_7] [VARCHAR](1000) NULL,
    [modification_type_8] [VARCHAR](1000) NULL,
    [modification_type_9] [VARCHAR](1000) NULL,
    [modification_type_10] [VARCHAR](1000) NULL,
    [modification_type_11] [VARCHAR](1000) NULL,
    [modification_type_12] [VARCHAR](1000) NULL,
    [modification_type_13] [VARCHAR](1000) NULL,
    [modification_type_14] [VARCHAR](1000) NULL,
    [modification_type_15] [VARCHAR](1000) NULL,
    [modification_type_16] [VARCHAR](1000) NULL,
    [modification_type_17] [VARCHAR](1000) NULL,
    [modification_si_1] [MONEY] NULL,
    [modification_si_2] [MONEY] NULL,
    [modification_si_3] [MONEY] NULL,
    [modification_si_4] [MONEY] NULL,
    [modification_si_5] [MONEY] NULL,
    [modification_si_6] [MONEY] NULL,
    [modification_si_7] [MONEY] NULL,
    [modification_si_8] [MONEY] NULL,
    [modification_si_9] [MONEY] NULL,
    [modification_si_10] [MONEY] NULL,
    [modification_si_11] [MONEY] NULL,
    [modification_si_12] [MONEY] NULL,
    [modification_si_13] [MONEY] NULL,
    [modification_si_14] [MONEY] NULL,
    [modification_si_15] [MONEY] NULL,
    [modification_si_16] [MONEY] NULL,
    [modification_si_17] [MONEY] NULL,
    [attachment_type_cnt] [INT] NULL,
    [attachment_type_flag_1] [VARCHAR](1) NULL,
    [attachment_type_1] [VARCHAR](1000) NULL,
    [attachment_type_2] [VARCHAR](1000) NULL,
    [attachment_type_3] [VARCHAR](1000) NULL,
    [attachment_type_4] [VARCHAR](1000) NULL,
    [attachment_type_5] [VARCHAR](1000) NULL,
    [attachment_type_6] [VARCHAR](1000) NULL,
    [attachment_type_7] [VARCHAR](1000) NULL,
    [attachment_type_8] [VARCHAR](1000) NULL,
    [attachment_type_9] [VARCHAR](1000) NULL,
    [attachment_type_10] [VARCHAR](1000) NULL,
    [attachment_type_11] [VARCHAR](1000) NULL,
    [attachment_type_12] [VARCHAR](1000) NULL,
    [attachment_type_13] [VARCHAR](1000) NULL,
    [attachment_type_14] [VARCHAR](1000) NULL,
    [attachment_type_15] [VARCHAR](1000) NULL,
    [attachment_type_16] [VARCHAR](1000) NULL,
    [attachment_type_17] [VARCHAR](1000) NULL,
    [attachment_si_1] [MONEY] NULL,
    [attachment_si_2] [MONEY] NULL,
    [attachment_si_3] [MONEY] NULL,
    [attachment_si_4] [MONEY] NULL,
    [attachment_si_5] [MONEY] NULL,
    [attachment_si_6] [MONEY] NULL,
    [attachment_si_7] [MONEY] NULL,
    [attachment_si_8] [MONEY] NULL,
    [attachment_si_9] [MONEY] NULL,
    [attachment_si_10] [MONEY] NULL,
    [attachment_si_11] [MONEY] NULL,
    [attachment_si_12] [MONEY] NULL,
    [attachment_si_13] [MONEY] NULL,
    [attachment_si_14] [MONEY] NULL,
    [attachment_si_15] [MONEY] NULL,
    [attachment_si_16] [MONEY] NULL,
    [attachment_si_17] [MONEY] NULL,
    [youngdriver_DOB_cnt] [INT] NULL,
    [youngdriver_DOB_flag_1] [VARCHAR](1) NULL,
    [youngdriver_DOB_1] [DATE] NULL,
    [youngdriver_DOB_2] [DATE] NULL,
    [youngdriver_DOB_3] [DATE] NULL,
    [youngdriver_DOB_4] [DATE] NULL,
    [youngdriver_DOB_5] [DATE] NULL,
    [youngdriver_DOB_6] [DATE] NULL,
    [youngdriver_DOB_7] [DATE] NULL,
    [youngdriver_DOB_8] [DATE] NULL,
    [youngdriver_DOB_9] [DATE] NULL,
    [youngdriver_DOB_10] [DATE] NULL,
    [youngdriver_DOB_11] [DATE] NULL,
    [youngdriver_DOB_12] [DATE] NULL,
    [youngdriver_DOB_13] [DATE] NULL,
    [youngdriver_DOB_14] [DATE] NULL,
    [youngdriver_DOB_15] [DATE] NULL,
    [youngdriver_DOB_16] [DATE] NULL,
    [youngdriver_DOB_17] [DATE] NULL,
    [youngdriver_AgeObtain_1] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_2] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_3] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_4] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_5] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_6] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_7] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_8] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_9] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_10] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_11] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_12] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_13] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_14] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_15] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_16] [VARCHAR](10) NULL,
    [youngdriver_AgeObtain_17] [VARCHAR](10) NULL,
    [party_type_cnt] [INT] NULL,
    [party_type_flag_1] [VARCHAR](1) NULL,
    [party_type_1] [VARCHAR](100) NULL,
    [party_type_2] [VARCHAR](100) NULL,
    [party_type_3] [VARCHAR](100) NULL,
    [party_type_4] [VARCHAR](100) NULL,
    [party_type_5] [VARCHAR](100) NULL,
    [party_type_6] [VARCHAR](100) NULL,
    [party_type_7] [VARCHAR](100) NULL,
    [party_type_8] [VARCHAR](100) NULL,
    [party_type_9] [VARCHAR](100) NULL,
    [party_type_10] [VARCHAR](100) NULL,
    [party_type_11] [VARCHAR](100) NULL,
    [party_type_12] [VARCHAR](100) NULL,
    [party_type_13] [VARCHAR](100) NULL,
    [party_type_14] [VARCHAR](100) NULL,
    [party_type_15] [VARCHAR](100) NULL,
    [party_type_16] [VARCHAR](100) NULL,
    [party_type_17] [VARCHAR](100) NULL,
    [veh_purpose_cnt] [INT] NULL,
    [veh_Purpose_1] [VARCHAR](8000) NULL,
    [veh_Purpose_2] [VARCHAR](8000) NULL,
    [veh_Purpose_3] [VARCHAR](8000) NULL,
    [veh_Purpose_4] [VARCHAR](8000) NULL,
    [veh_Purpose_5] [VARCHAR](8000) NULL,
    [veh_Purpose_6] [VARCHAR](8000) NULL,
    [veh_Purpose_7] [VARCHAR](8000) NULL,
    [veh_Purpose_8] [VARCHAR](8000) NULL,
    [veh_Purpose_9] [VARCHAR](8000) NULL,
    [veh_Purpose_10] [VARCHAR](8000) NULL,
    [veh_Purpose_11] [VARCHAR](8000) NULL,
    [veh_Purpose_12] [VARCHAR](8000) NULL,
    [veh_Purpose_13] [VARCHAR](8000) NULL,
    [veh_Purpose_14] [VARCHAR](8000) NULL,
    [veh_Purpose_15] [VARCHAR](8000) NULL,
    [veh_Purpose_16] [VARCHAR](8000) NULL,
    [veh_Purpose_17] [VARCHAR](8000) NULL,
    [accessory_si] [MONEY] NULL,
    [modification_si] [MONEY] NULL,
    [attachments_si] [MONEY] NULL,
    [policy_status] [VARCHAR](9)  NULL,
    [bound_flag] [VARCHAR](1) NULL,
    [quote_flag] [VARCHAR](1) NULL,
    [declined_flag] [VARCHAR](1) NULL,
    [referral_flag] [VARCHAR](1) NULL,
    [policyCharacteristicsLocator] [VARCHAR](50) NULL,
    [coverage_start_date] [DATETIME] NULL,
    [coverage_end_date] [DATETIME] NULL
);
CREATE TABLE [#renewals]
(
	[policyLocator] [varchar](50) NULL,
	[renewal_count] [int] NULL,
	[renewal_date] [datetime] NULL,
	[renewal_effective_date] [datetime] NULL,
	[renewal_modificationNumber] [tinyint] NULL,
	[renewal_quote_date] [datetime] NULL
);
CREATE TABLE [#policies]
(
    [policy_id_ren_cnt] [VARCHAR](50) NOT NULL,
    [renewal_count] [INT] NOT NULL,
    [policy_id] [VARCHAR](50) NULL,
    [quote_date_csv] [DATETIME] NULL,
    [eff_start_date_csv] [DATETIME] NULL,
    [eff_end_date_csv] [DATETIME] NULL,
    [product] [VARCHAR](50) NULL,
    [insured_name] [VARCHAR](250) NULL,
    [insured_address1] [VARCHAR](500) NULL,
    [insured_address2] [VARCHAR](500) NULL,
    [policy_suburb] [VARCHAR](100) NULL,
    [policy_state] [VARCHAR](20) NULL,
    [policy_postalcode] [VARCHAR](10) NULL,
    [gnaf_id] [VARCHAR](50) NULL,
    [occupation] [VARCHAR](500) NULL,
    [OccupationCode] [VARCHAR](20) NULL,
    [broker_id] [VARCHAR](100) NULL,
    [broker_firstname] [VARCHAR](100) NULL,
    [broker_lastname] [VARCHAR](100) NULL,
    [is_holdingbroker] [VARCHAR](100) NULL,
    [broker_email] [VARCHAR](100) NULL,
    [broker_fax] [VARCHAR](30) NULL,
    [broker_mobile] [VARCHAR](30) NULL,
    [broker_phone] [VARCHAR](30) NULL,
    [holding_uw] [VARCHAR](100) NULL,
    [installment_flag] [VARCHAR](1) NOT NULL,
    [itc_percent] [VARCHAR](10) NULL,
    [stampduty_flag] [VARCHAR](3) NULL,
    [fees] [MONEY] NULL,
    [gross_fees] [MONEY] NULL,
    [policyfees_currency] [VARCHAR](3) NOT NULL,
    [vehicle_cnt] [INT] NULL,
    [policy_status] [VARCHAR](9)  NULL,
    [cancellation_flag] [VARCHAR](1) NOT NULL,
    [bankruptcy_flag] [VARCHAR](1) NOT NULL,
    [insolvency_flag] [VARCHAR](1) NOT NULL,
    [criminal_flag] [VARCHAR](1) NOT NULL,
    [civil_flag] [VARCHAR](1) NOT NULL,
    [other_flag] [VARCHAR](1) NOT NULL,
    [influence_flag] [VARCHAR](1) NOT NULL,
    [suspension_flag] [VARCHAR](1) NOT NULL,
    [driving_flag] [VARCHAR](1) NOT NULL,
    [declineinsurance_flag] [VARCHAR](1) NOT NULL,
    [civil_cnt] [INT] NOT NULL,
    [cancellation_cnt] [INT] NOT NULL,
    [bankruptcy_cnt] [INT] NOT NULL,
    [insolvency_cnt] [INT] NOT NULL,
    [criminal_cnt] [INT] NOT NULL,
    [other_cnt] [INT] NOT NULL,
    [influence_cnt] [VARCHAR](1) NOT NULL,
    [suspension_cnt] [INT] NOT NULL,
    [driving_cnt] [INT] NOT NULL,
    [declineinsurance_cnt] [INT] NOT NULL,
    [commercial_premium_policy] [MONEY] NULL,
    [technical_premium_policy] [MONEY] NULL,
    [premium_currency] [VARCHAR](10) NULL,
    [fileclaim_flag] [VARCHAR](1) NOT NULL,
    [fileclaim_cnt] [INT] NOT NULL,
    [fileclaim_amt] [MONEY] NULL,
    [fileclaim_cnt_12] [INT] NOT NULL,
    [fileclaim_amt_12] [MONEY] NULL,
    [fileclaim_cnt_36] [INT] NOT NULL,
    [fileclaim_amt_36] [MONEY] NULL,
    [fileclaim_cnt_nws] [INT] NOT NULL,
    [fileclaim_amt_nws] [MONEY] NULL,
    [fileclaim_cnt_12_nws] [INT] NOT NULL,
    [fileclaim_amt_12_nws] [MONEY] NULL,
    [fileclaim_cnt_36_nws] [INT] NOT NULL,
    [fileclaim_amt_36_nws] [MONEY] NULL,
    [declineclaim_flag] [VARCHAR](1) NOT NULL,
    [declineclaim_cnt] [INT] NULL,
    [declineclaim_amt] [MONEY] NULL,
    [veh_purpose_cnt] [INT] NOT NULL,
    [accessory_type_cnt] [INT] NULL,
    [modification_type_cnt] [INT] NULL,
    [attachment_type_cnt] [INT] NULL,
    [youngdriver_dob_cnt] [INT] NULL,
    [party_type_cnt] [INT] NULL,
    [bound_flag] [VARCHAR](1) NULL,
    [quote_flag] [VARCHAR](1) NULL,
    [declined_flag] [VARCHAR](1) NULL,
    [referral_flag] [VARCHAR](1) NULL,
    [prem_adjustment] [NUMERIC](19, 4) NULL,
    [comm_adjustment] [NUMERIC](19, 4) NULL--,
	
 --   [policyCharacteristicsLocator] [VARCHAR](50) NULL,
	--used_pcl [VARCHAR](50) NULL
);

DECLARE @policy_id VARCHAR(50),
        @renewal_modificationNumber INT,
        @renewal_count INT,
        @vehicle_count INT,
        @actual_vehicle_count INT,
        @do_insert BIT = 0;

DECLARE db_cursor CURSOR FOR
SELECT TOP 10000
       policyLocator
FROM
(
    SELECT 
           p.policyLocator, max(eventDatetime) as eventDatetime
    FROM AW_SRC.socotra.policies p
        JOIN AW_SRC.socotra.modifications m
            ON m.policyLocator = p.policyLocator
        JOIN AW_SRC.socotra.eventStream es
            ON p.policyLocator = es.locatorValue
    WHERE 1 = 1
        AND ISNULL(es.sent_to_pricing, 0) = 0

		  group by p.policyLocator
		  
) AS a order by eventDatetime desc ;

OPEN db_cursor;
FETCH NEXT FROM db_cursor
INTO @policy_id;

WHILE @@FETCH_STATUS = 0
BEGIN



    INSERT INTO #renewals
    SELECT m.policyLocator,
           COUNT(DISTINCT modificationNumber) AS renewal_count,
           MAX(createdTimestamp) AS renewal_date,
           MAX(effectiveTimestamp) AS renewal_effective_date,
           MAX(modificationNumber) AS renewal_modificationNumber,
           MIN(m.createdTimestamp) AS renewal_quote_date
    FROM AW_SRC.socotra.modifications m
    WHERE 1 = 1
          AND policyLocator = @policy_id
          AND modificationName = 'modification.policy.renew'
    GROUP BY policyLocator;

	SET @renewal_modificationNumber = null 
	--SELECT @renewal_modificationNumber AS before_
    SELECT TOP 1
           @renewal_modificationNumber = ISNULL(renewal_modificationNumber, 250)
    FROM #renewals
	WHERE policyLocator = @policy_id;

	SELECT @renewal_modificationNumber = isnull(@renewal_modificationNumber,250)
	--SELECT  @renewal_modificationNumber AS after_

INSERT INTO #original_policy_endorsements
(
    policyLocator,
    modificationLocator,
    policyCharacteristicsLocator,
    modificationNumber,
    latest_endorsement,
    effective_endorsement_number,
    use_the_date,
    renewal_count,
    renewal_date,
    renewal_effective_date,
    renewal_modificationNumber,
    policy_quote_date,
    modificationName,
    effectiveTimestamp
)
SELECT  policyLocator,
    modificationLocator,
    policyCharacteristicsLocator,
    modificationNumber,
    latest_endorsement,
    effective_endorsement_number,
    use_the_date,
    renewal_count,
    renewal_date,
    renewal_effective_date,
    renewal_modificationNumber,
    policy_quote_date,
    modificationName,
    effectiveTimestamp FROM (
    SELECT m.policyLocator,
           m.modificationLocator,
           m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,
           m.modificationNumber,
           RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement,
           RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber ASC) AS effective_endorsement_number,
           m.effectiveTimestamp AS use_the_date,
           0 AS renewal_count,
           CAST(NULL AS DATETIME) AS renewal_date,
           CAST(NULL AS DATETIME) AS renewal_effective_date,
           CAST(NULL AS int ) AS renewal_modificationNumber,
           p.createdTimestamp AS policy_quote_date,
           m.modificationName,
           m.effectiveTimestamp
    FROM AW_SRC.socotra.modifications m
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = m.policyLocator
    WHERE 1 = 1
          --AND m.newPolicyCharacteristicsLocator IS NOT NULL -- [PR20191001]
          AND p.policyLocator = @policy_id
          AND m.modificationNumber < @renewal_modificationNumber
		  ) as a;


INSERT INTO #original_policy_endorsements
(
    policyLocator,
    modificationLocator,
    policyCharacteristicsLocator,
    modificationNumber,
    latest_endorsement,
    effective_endorsement_number,
    use_the_date,
    renewal_count,
    renewal_date,
    renewal_effective_date,
    renewal_modificationNumber,
    policy_quote_date,
    modificationName,
    effectiveTimestamp
)
SELECT  policyLocator,
    modificationLocator,
    policyCharacteristicsLocator,
    modificationNumber,
    latest_endorsement,
    effective_endorsement_number,
    use_the_date,
    renewal_count,
    renewal_date,
    renewal_effective_date,
    renewal_modificationNumber,
    renewal_quote_date,
    modificationName,
    effectiveTimestamp FROM (
    SELECT m.policyLocator,
           m.modificationLocator,
           m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,
           m.modificationNumber,
           RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS latest_endorsement,
           RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber ASC) AS effective_endorsement_number,
           r.renewal_effective_date - 1 AS use_the_date,
           r.renewal_count,
           r.renewal_date,
           r.renewal_effective_date,
           r.renewal_modificationNumber,
           r.renewal_quote_date,
           m.modificationName,
           m.effectiveTimestamp
    FROM AW_SRC.socotra.modifications m
        JOIN #renewals r
            ON r.policyLocator = m.policyLocator
               AND m.modificationNumber >= r.renewal_modificationNumber
    WHERE 1 = 1
          --AND m.newPolicyCharacteristicsLocator IS NOT NULL -- [PR20191001]
		   AND m.policyLocator = @policy_id ) as b;

  
    TRUNCATE TABLE #renewals; --holds ONLY current pL date
    FETCH NEXT FROM db_cursor
    INTO @policy_id;
END;

CLOSE db_cursor;
DEALLOCATE db_cursor;


/******Stage current run policies to a temp table*****/
IF OBJECT_ID('AW_SRC.socotra.currentSASload_policies') IS NOT NULL
DROP TABLE AW_SRC.socotra.currentSASload_policies;

SELECT DISTINCT policyLocator
INTO AW_SRC.socotra.currentSASload_policies
FROM #original_policy_endorsements;

/**********case when newPolicyCharacteristicsLocator IS NULL [PR20191001]*****/
UPDATE e1 
SET e1.policyCharacteristicsLocator = e2.policyCharacteristicsLocator
FROM #original_policy_endorsements e1  
LEFT JOIN #original_policy_endorsements e2
ON e1.policyLocator = e2.policyLocator
AND e1.renewal_count = e2.renewal_count
AND e1.latest_endorsement = e2.latest_endorsement -1
WHERE 1=1
AND e1.policyCharacteristicsLocator IS NULL
AND e2.policyCharacteristicsLocator IS NOT NULL
AND e1.latest_endorsement = 1;

/*************START POLICY****************************/
;
WITH claim_history
AS (SELECT summed_claims.policy_id,
           SUM(summed_claims.clm_count_total) AS clm_count_total,
           SUM(summed_claims.clm_count_12_months) AS clm_count_12_months,
           SUM(summed_claims.clm_count_36_months) AS clm_count_36_months,
           SUM(summed_claims.claim_amt_total) AS claim_amt_total,
           SUM(summed_claims.claim_amt_12_months) AS claim_amt_12_months,
           SUM(summed_claims.claim_amt_36_months) AS claim_amt_36_months,
           SUM(summed_claims.clm_count_total_at_fault) AS clm_count_total_at_fault,
           SUM(summed_claims.clm_count_12_months_at_fault) AS clm_count_12_months_at_fault,
           SUM(summed_claims.clm_count_36_months_at_fault) AS clm_count_36_months_at_fault,
           SUM(summed_claims.claim_amt_total_at_fault) AS claim_amt_total_at_fault,
           SUM(summed_claims.claim_amt_12_months_at_fault) AS claim_amt_12_months_at_fault,
           SUM(summed_claims.claim_amt_36_months_at_fault) AS claim_amt_36_months_at_fault,
           --summed_claims.driver_name,
           summed_claims.policyCharacteristicsLocator
    FROM
    (
        SELECT c.policy_id,
               c.clm_count_total,
               c.clm_count_12_months,
               c.clm_count_36_months,
               c.claim_amt_total,
               c.claim_amt_12_months,
               c.claim_amt_36_months,
               c.clm_count_total_at_fault,
               c.clm_count_12_months_at_fault,
               c.clm_count_36_months_at_fault,
               c.claim_amt_total_at_fault,
               c.claim_amt_12_months_at_fault,
               c.claim_amt_36_months_at_fault,
               c.policyCharacteristicsLocator
        FROM
        (
            SELECT p.policyDisplayId AS policy_id,
                   'Y' AS claim_flag,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' ) THEN
                           1
                       ELSE
                           0
                   END AS clm_count_total_at_fault,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' )
                            AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                           1
                       ELSE
                           0
                   END AS clm_count_12_months_at_fault,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' )
                            AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                           1
                       ELSE
                           0
                   END AS clm_count_36_months_at_fault,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' ) THEN
                           CAST(b.claim_amount AS MONEY)
                       ELSE
                           0.00
                   END AS claim_amt_total_at_fault,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' )
                            AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                           CAST(b.claim_amount AS MONEY)
                       ELSE
                           0.00
                   END AS claim_amt_12_months_at_fault,
                   CASE
                       WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked', 'Theft' )
                            AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                           CAST(b.claim_amount AS MONEY)
                       ELSE
                           0.00
                   END AS claim_amt_36_months_at_fault,
                   1 AS clm_count_total,
                   CASE
                       WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                           1
                       ELSE
                           0
                   END AS clm_count_12_months,
                   CASE
                       WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                           1
                       ELSE
                           0
                   END AS clm_count_36_months,
                   CAST(b.claim_amount AS MONEY) AS claim_amt_total,
                   CASE
                       WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                           CAST(b.claim_amount AS MONEY)
                       ELSE
                           0.00
                   END AS claim_amt_12_months,
                   CASE
                       WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                           CAST(b.claim_amount AS MONEY)
                       ELSE
                           0.00
                   END AS claim_amt_36_months,
                   b.claim_driver AS driver_name,
                   --b.claim_fault AS claim_fault ,
                   --b.claim_desc AS details_incident ,
                   b.policyCharacteristicsLocator
            FROM socotra.claims_incurred_group b
                LEFT JOIN socotra.policyCharacteristics pc
                    ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
                LEFT JOIN socotra.policies p
                    ON p.policyLocator = pc.policyLocator
            WHERE pc.replacedTimestamp = '1900-01-01'
                  AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
            GROUP BY p.policyDisplayId,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 ) THEN
                             CAST(b.claim_amount AS MONEY)
                         ELSE
                             0.00
                     END,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 )
                              AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                             CAST(b.claim_amount AS MONEY)
                         ELSE
                             0.00
                     END,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 )
                              AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                             CAST(b.claim_amount AS MONEY)
                         ELSE
                             0.00
                     END,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 ) THEN
                             1
                         ELSE
                             0
                     END,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 )
                              AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                             1
                         ELSE
                             0
                     END,
                     CASE
                         WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                   'Theft'
                                                 )
                              AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                             1
                         ELSE
                             0
                     END,
                     CASE
                         WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                             1
                         ELSE
                             0
                     END,
                     CASE
                         WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                             1
                         ELSE
                             0
                     END,
                     CAST(b.claim_amount AS MONEY),
                     CASE
                         WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                             CAST(b.claim_amount AS MONEY)
                         ELSE
                             0.00
                     END,
                     CASE
                         WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                             CAST(b.claim_amount AS MONEY)
                         ELSE
                             0.00
                     END,
                     b.claim_driver,
                     b.policyCharacteristicsLocator
        ) c
    ) AS summed_claims
    GROUP BY summed_claims.policy_id,
             --summed_claims.driver_name,
             summed_claims.policyCharacteristicsLocator),
     policy_decl
AS (SELECT pivot_decl.policyCharacteristicsLocator,
           ISNULL(pivot_decl.civil, 0) AS cnt_civil,
           ISNULL(pivot_decl.cancelled, 0) AS cnt_cancelled,
           ISNULL(pivot_decl.bankrupt, 0) AS cnt_bankruptcy,
           ISNULL(pivot_decl.insolvent, 0) AS cnt_insolvency,
           ISNULL(pivot_decl.criminal, 0) AS cnt_criminal,
           ISNULL(pivot_decl.other, 0) AS cnt_other,
           ISNULL(pivot_decl.conviction, 0) AS cnt_conviction,
           ISNULL(pivot_decl.driverrestricted, 0) AS cnt_driverrestricted,
           ISNULL(pivot_decl.driving, 0) AS cnt_driving,
           ISNULL(pivot_decl.insurance, 0) AS cnt_insurance
    FROM
    (
        SELECT decl_m.policyCharacteristicsLocator,
               decl_m.decl_type,
               COUNT(decl_m.Id) AS decl_cnt
        FROM
        (
            SELECT p.policyCharacteristicsLocator,
                   decl.decl_type,
                   decl.Id,
                   RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
            FROM AW_SRC.socotra.policyCharacteristics pc WITH (NOLOCK)
                LEFT JOIN
                (
                    SELECT groupLocator AS Id,
                           'civil' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.civil_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'cancelled' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.imposed_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'bankrupt' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.bankrupt_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'insolvent' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.insolvent_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'criminal' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.criminal_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'other' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.other_disclosure_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'conviction' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.driver_alcohol_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'driverrestricted' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.driver_restricted_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'driving' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.driver_traffic_group WITH (NOLOCK)
                    UNION ALL
                    SELECT groupLocator AS Id,
                           'insurance' AS decl_type,
                           policyCharacteristicsLocator
                    FROM AW_SRC.socotra.driver_refused_group WITH (NOLOCK)
                ) decl
                    ON decl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
                INNER JOIN #original_policy_endorsements p
                    ON p.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
            WHERE pc.replacedTimestamp = '1900-01-01 00:00:00.000'
        ) decl_m
        WHERE decl_m.is_current = 1
        GROUP BY decl_m.policyCharacteristicsLocator,
                 decl_m.decl_type
    ) AS decl_list
    PIVOT
    (
        MAX(decl_list.decl_cnt)
        FOR decl_type IN ([civil], [cancelled], [bankrupt], [insolvent], [criminal], [other], [conviction],
                          [driverrestricted], [driving], [insurance]
                         )
    ) AS pivot_decl),
     accessories
AS (SELECT policyLocator,
           exposureCharacteristicsLocator,
           SUM(sum_insured) AS sum_insured,
           COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, accessory_type)) AS exposure_level_accessory_type_count,
           COUNT(DISTINCT CONCAT(policyLocator, accessory_type)) AS policy_level_accessory_type_count
    FROM AW_SRC.socotra.vehicle_accessories_group
    GROUP BY policyLocator,
             exposureCharacteristicsLocator),
     attachments
AS (SELECT policyLocator,
           exposureCharacteristicsLocator,
           SUM(sum_insured) AS sum_insured,
           COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, attachment_type)) AS exposure_level_attachment_type_count,
           COUNT(DISTINCT CONCAT(policyLocator, attachment_type)) AS policy_level_attachment_type_count
    FROM AW_SRC.socotra.vehicle_attachments_group
    GROUP BY policyLocator,
             exposureCharacteristicsLocator),
     vehicle_modificiations
AS (SELECT policyLocator,
           exposureCharacteristicsLocator,
           SUM(sum_insured) AS sum_insured,
           COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, modification_type)) AS exposure_level_modification_type_count,
           COUNT(DISTINCT CONCAT(policyLocator, modification_type)) AS policy_level_modification_type_count
    FROM AW_SRC.socotra.vehicle_modifications_group
    GROUP BY policyLocator,
             exposureCharacteristicsLocator),
     young_drivers
AS (SELECT policyLocator,
           exposureCharacteristicsLocator,
           COUNT(DISTINCT
                    CONCAT(
                              exposureCharacteristicsLocator,
                              driver_firstname,
                              driver_lastname,
                              driver_dob,
                              driver_age_licensed
                          )
                ) AS exposure_level_young_driver_count,
           COUNT(DISTINCT CONCAT(policyLocator, driver_firstname, driver_lastname, driver_dob, driver_age_licensed)) AS policy_level_young_driver_count
    FROM AW_SRC.socotra.vehicle_drivers_group
    GROUP BY policyLocator,
             exposureCharacteristicsLocator),
     quote_dates
AS (SELECT policyLocator,
           createdTimestamp AS original_policy_quote_date
    FROM AW_SRC.socotra.modifications
    WHERE modificationNumber = 0),
     parties
AS (SELECT policyLocator,
           exposureCharacteristicsLocator,
           COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, financing_type)) AS exposure_level_party_type_count,
           COUNT(DISTINCT CONCAT(policyLocator, financing_type)) AS policy_level_party_type_count
    FROM AW_SRC.socotra.vehicle_interested_parties_group
    GROUP BY policyLocator,
             exposureCharacteristicsLocator),
     renewal_list
AS (SELECT policyLocator,
           COUNT(DISTINCT modificationNumber) AS renewal_count,
           MAX(createdTimestamp) AS latest_quote_date_used_for_renewal
    FROM AW_SRC.socotra.modifications
    WHERE 1 = 1
          AND modificationName = 'modification.policy.renew'
    GROUP BY policyLocator),
     driving
AS (SELECT DISTINCT
           a.policyLocator,
           a.driving_cnt
    FROM
    (
        SELECT dtg.policyLocator,
               dtg.policyCharacteristicsLocator,
               COUNT(DISTINCT CONCAT(driver_traffic_desc, driver_traffic_date, driver_traffic_name)) AS driving_cnt
        FROM AW_SRC.socotra.driver_traffic_group dtg
            JOIN AW_SRC.socotra.policyCharacteristics pchar
                ON pchar.policyCharacteristicsLocator = dtg.policyCharacteristicsLocator
        GROUP BY dtg.policyLocator,
                 dtg.policyCharacteristicsLocator
    ) AS a ),
     declined_claims
AS (SELECT policyCharacteristicsLocator,
           COUNT(DISTINCT
                    CONCAT(claim_declined_loss_date, claim_declined_amount, claim_declined_driver, claim_declined_desc)
                ) AS declined_claim_cnt,
           SUM(CAST(claim_declined_amount AS MONEY)) AS claim_declined_amount
    FROM AW_SRC.socotra.claims_declined_group
    GROUP BY policyCharacteristicsLocator),
     unique_pc
AS (SELECT pchar.*
    FROM AW_SRC.socotra.policyCharacteristics pchar
        JOIN #original_policy_endorsements orig
            ON orig.policyCharacteristicsLocator = pchar.policyCharacteristicsLocator
    WHERE orig.latest_endorsement = 1
          AND orig.renewal_count = 0),
     unique_pc_1
AS (SELECT pchar.*
    FROM AW_SRC.socotra.policyCharacteristics pchar
        JOIN #original_policy_endorsements orig
            ON orig.policyCharacteristicsLocator = pchar.policyCharacteristicsLocator
    WHERE orig.latest_endorsement = 1
          AND orig.renewal_count = 1)
INSERT INTO #policies
(
    policy_id_ren_cnt,
    renewal_count,
    policy_id,
    quote_date_csv,
    eff_start_date_csv,
    eff_end_date_csv,
    product,
    insured_name,
    insured_address1,
    insured_address2,
    policy_suburb,
    policy_state,
    policy_postalcode,
    gnaf_id,
    occupation,
    OccupationCode,
    broker_id,
    broker_firstname,
    broker_lastname,
    is_holdingbroker,
    broker_email,
    broker_fax,
    broker_mobile,
    broker_phone,
    holding_uw,
    installment_flag,
    itc_percent,
    stampduty_flag,
    fees,
    gross_fees,
    policyfees_currency,
    vehicle_cnt,
    policy_status,
    cancellation_flag,
    bankruptcy_flag,
    insolvency_flag,
    criminal_flag,
    civil_flag,
    other_flag,
    influence_flag,
    suspension_flag,
    driving_flag,
    declineinsurance_flag,
    civil_cnt,
    cancellation_cnt,
    bankruptcy_cnt,
    insolvency_cnt,
    criminal_cnt,
    other_cnt,
    influence_cnt,
    suspension_cnt,
    driving_cnt,
    declineinsurance_cnt,
    commercial_premium_policy,
    technical_premium_policy,
    premium_currency,
    fileclaim_flag,
    fileclaim_cnt,
    fileclaim_amt,
    fileclaim_cnt_12,
    fileclaim_amt_12,
    fileclaim_cnt_36,
    fileclaim_amt_36,
    fileclaim_cnt_nws,
    fileclaim_amt_nws,
    fileclaim_cnt_12_nws,
    fileclaim_amt_12_nws,
    fileclaim_cnt_36_nws,
    fileclaim_amt_36_nws,
    declineclaim_flag,
    declineclaim_cnt,
    declineclaim_amt,
    veh_purpose_cnt,
    accessory_type_cnt,
    modification_type_cnt,
    attachment_type_cnt,
    youngdriver_dob_cnt,
    party_type_cnt,
    bound_flag,
    quote_flag,
    declined_flag,
    referral_flag,
    prem_adjustment,
    comm_adjustment
)
SELECT policy_id_ren_cnt,
       renewal_count,
       policy_id,
       quote_date_csv = CASE
                            WHEN DATEPART(HOUR, quote_date_csv) = 22 THEN
                                DATEADD(HOUR, 2, quote_date_csv)
                            WHEN DATEPART(HOUR, quote_date_csv) = 23 THEN
                                DATEADD(HOUR, 1, quote_date_csv)
                            ELSE
                                quote_date_csv
                        END,
       CASE
           WHEN DATEPART(HOUR, eff_start_date_csv) = 22 THEN
               DATEADD(HOUR, 2, eff_start_date_csv)
           WHEN DATEPART(HOUR, eff_start_date_csv) = 23 THEN
               DATEADD(HOUR, 1, eff_start_date_csv)
           ELSE
               eff_start_date_csv
       END,
       eff_end_date_csv = CASE
                              WHEN DATEPART(HOUR, eff_end_date_csv) = 22 THEN
                                  DATEADD(HOUR, 2, eff_end_date_csv)
                              WHEN DATEPART(HOUR, eff_end_date_csv) = 23 THEN
                                  DATEADD(HOUR, 1, eff_end_date_csv)
                              ELSE
                                  eff_end_date_csv
                          END,
       product,
       insured_name,
       insured_address1,
       insured_address2,
       policy_suburb,
       policy_state,
       policy_postalcode,
       gnaf_id,
       occupation,
       OccupationCode,
       broker_id,
       broker_firstname,
       broker_lastname,
       is_holdingbroker,
       broker_email,
       broker_fax,
       broker_mobile,
       broker_phone,
       holding_uw,
       installment_flag,
       itc_percent,
       stampduty_flag,
       fees,
       gross_fees,
       policyfees_currency,
       vehicle_cnt,
       policy_status,
       cancellation_flag,
       bankruptcy_flag,
       insolvency_flag,
       criminal_flag,
       civil_flag,
       other_flag,
       influence_flag,
       suspension_flag,
       driving_flag,
       declineinsurance_flag,
       civil_cnt,
       cancellation_cnt,
       bankruptcy_cnt,
       insolvency_cnt,
       criminal_cnt,
       other_cnt,
       influence_cnt,
       suspension_cnt,
       driving_cnt,
       declineinsurance_cnt,
       commercial_premium_policy,
       technical_premium_policy,
       premium_currency,
       fileclaim_flag,
       fileclaim_cnt,
       fileclaim_amt,
       fileclaim_cnt_12,
       fileclaim_amt_12,
       fileclaim_cnt_36,
       fileclaim_amt_36,
       fileclaim_cnt_nws,
       fileclaim_amt_nws,
       fileclaim_cnt_12_nws,
       fileclaim_amt_12_nws,
       fileclaim_cnt_36_nws,
       fileclaim_amt_36_nws,
       declineclaim_flag,
       declineclaim_cnt,
       declineclaim_amt,
       veh_purpose_cnt,
       accessory_type_cnt,
       modification_type_cnt,
       attachment_type_cnt,
       youngdriver_dob_cnt,
       party_type_cnt,
       bound_flag,
       quote_flag,
       declined_flag,
       referral_flag,
       prem_adjustment,
       comm_adjustment
FROM
(
    SELECT CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1))) AS policy_id_ren_cnt,
           o.renewal_count,
           p.policyDisplayId AS policy_id,
           o.policy_quote_date AS quote_date_csv,
           CASE
               WHEN o.renewal_effective_date IS NULL THEN
                   pc.policyStartTimestamp
               ELSE
                   o.renewal_effective_date
           END AS eff_start_date_csv,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.endTimestamp
               ELSE
                   upc1.endTimestamp
           END AS eff_end_date_csv,
           p.productName AS product,
           CASE
               WHEN o.renewal_count = 0 THEN
                   UPPER(upc.insured)
               ELSE
                   UPPER(upc1.insured)
           END AS insured_name,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.address1
               ELSE
                   upc1.address1
           END AS insured_address1,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.address2
               ELSE
                   upc1.address2
           END AS insured_address2,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.suburb
               ELSE
                   upc1.suburb
           END AS policy_suburb,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.state
               ELSE
                   upc1.state
           END AS policy_state,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.postcode
               ELSE
                   upc1.postcode
           END AS policy_postalcode,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.gnaf_id
               ELSE
                   upc1.gnaf_id
           END AS gnaf_id,
           oc.OccupationName AS occupation,
           oc.OccupationCode,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_id
               ELSE
                   upc1.broker_id
           END AS broker_id,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_firstname
               ELSE
                   upc1.broker_firstname
           END AS broker_firstname,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_lastname
               ELSE
                   upc1.broker_lastname
           END AS broker_lastname,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.holding_broker_q
               ELSE
                   upc1.holding_broker_q
           END AS is_holdingbroker,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_email
               ELSE
                   upc1.broker_email
           END AS broker_email,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_fax
               ELSE
                   upc1.broker_fax
           END AS broker_fax,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_mobile
               ELSE
                   upc1.broker_mobile
           END AS broker_mobile,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.broker_phone
               ELSE
                   upc1.broker_phone
           END AS broker_phone,
           CASE
               WHEN o.renewal_count = 0 THEN
                   UPPER(upc.holding_uw)
               ELSE
                   upc1.holding_uw
           END AS holding_uw,
           'N' AS installment_flag,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.itc_percentage
               ELSE
                   upc1.itc_percentage
           END AS itc_percent,
           CASE
               WHEN o.renewal_count = 0 THEN
                   CASE
                       WHEN upc.stamp_exemption = 'No' THEN
                           'No'
                       WHEN upc.stamp_exemption = 'Yes' THEN
                           'Yes'
                       ELSE
                           NULL
                   END
               ELSE
                   CASE
                       WHEN upc1.stamp_exemption = 'No' THEN
                           'No'
                       WHEN upc1.stamp_exemption = 'Yes' THEN
                           'Yes'
                       ELSE
                           NULL
                   END
           END AS stampduty_flag,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.fees
               ELSE
                   upc1.fees
           END AS fees,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.gross_fees
               ELSE
                   upc1.gross_fees
           END AS gross_fees,
           'AUD' AS policyfees_currency,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.num_vehicles
               ELSE
                   upc1.num_vehicles
           END AS vehicle_cnt,
           CASE
               WHEN o.modificationName = 'modification.policy.withdraw' THEN
                   'Withdrawn'
               WHEN o.modificationName = 'modification.policy.cancel' THEN
                   'Cancelled'
               ELSE
                   'Bound'
           END AS policy_status,
           cancellation_flag = CASE
                                   WHEN ISNULL(pd.cnt_cancelled, 0) > 0 THEN
                                       'Y'
                                   ELSE
                                       'N'
                               END,
           bankruptcy_flag = CASE
                                 WHEN ISNULL(pd.cnt_bankruptcy, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           insolvency_flag = CASE
                                 WHEN ISNULL(pd.cnt_insolvency, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           criminal_flag = CASE
                               WHEN ISNULL(pd.cnt_criminal, 0) > 0 THEN
                                   'Y'
                               ELSE
                                   'N'
                           END,
           civil_flag = CASE
                            WHEN ISNULL(pd.cnt_civil, 0) > 0 THEN
                                'Y'
                            ELSE
                                'N'
                        END,
           other_flag = CASE
                            WHEN ISNULL(pd.cnt_other, 0) > 0 THEN
                                'Y'
                            ELSE
                                'N'
                        END,
           influence_flag = CASE
                                WHEN ISNULL(pd.cnt_conviction, 0) > 0 THEN
                                    'Y'
                                ELSE
                                    'N'
                            END,
           suspension_flag = CASE
                                 WHEN ISNULL(pd.cnt_driverrestricted, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           driving_flag = CASE
                              WHEN ISNULL(pd.cnt_driving, 0) > 0 THEN
                                  'Y'
                              ELSE
                                  'N'
                          END,
           declineinsurance_flag = CASE
                                       WHEN ISNULL(pd.cnt_insurance, 0) > 0 THEN
                                           'Y'
                                       ELSE
                                           'N'
                                   END,
           ISNULL(pd.cnt_civil, 0) AS civil_cnt,
           ISNULL(pd.cnt_cancelled, 0) AS cancellation_cnt,
           ISNULL(pd.cnt_bankruptcy, 0) AS bankruptcy_cnt,
           ISNULL(pd.cnt_insolvency, 0) AS insolvency_cnt,
           ISNULL(pd.cnt_criminal, 0) AS criminal_cnt,
           ISNULL(pd.cnt_other, 0) AS other_cnt,
           '0' AS influence_cnt,
           --isnull(pd.cnt_conviction,0) AS criminal_cnt,
           ISNULL(pd.cnt_driverrestricted, 0) AS suspension_cnt,
           ISNULL(pd.cnt_driving, 0) AS driving_cnt,
           ISNULL(pd.cnt_insurance, 0) AS declineinsurance_cnt,
           SUM(ISNULL(perC.premium, 0.00)) AS commercial_premium_policy,
           SUM(ISNULL(perC.technicalPremium, 0.00)) AS technical_premium_policy,
           perC.premiumCurrency AS premium_currency,
           CASE
               WHEN ch.policy_id IS NULL THEN
                   'N'
               ELSE
                   'Y'
           END AS fileclaim_flag,
           ISNULL(ch.clm_count_total, 0) AS fileclaim_cnt,
           CAST(ISNULL(ch.claim_amt_total, 0.00) AS MONEY) AS fileclaim_amt,
           ISNULL(ch.clm_count_12_months, 0) AS fileclaim_cnt_12,
           CAST(ISNULL(ch.claim_amt_12_months, 0.00) AS MONEY) AS fileclaim_amt_12,
           ISNULL(ch.clm_count_36_months, 0) AS fileclaim_cnt_36,
           CAST(ISNULL(ch.claim_amt_36_months, 0.00) AS MONEY) AS fileclaim_amt_36,
           ISNULL(ch.clm_count_total_at_fault, 0) AS fileclaim_cnt_nws,
           CAST(ISNULL(ch.claim_amt_total_at_fault, 0.00) AS MONEY) AS fileclaim_amt_nws,
           ISNULL(ch.clm_count_12_months_at_fault, 0) AS fileclaim_cnt_12_nws,
           CAST(ISNULL(ch.claim_amt_12_months_at_fault, 0.00) AS MONEY) AS fileclaim_amt_12_nws,
           ISNULL(ch.clm_count_36_months_at_fault, 0) AS fileclaim_cnt_36_nws,
           CAST(ISNULL(ch.claim_amt_36_months_at_fault, 0.00) AS MONEY) AS fileclaim_amt_36_nws,
           CASE
               WHEN SUM(ISNULL(de_claims.declined_claim_cnt, 0)) > 0 THEN
                   'Y'
               ELSE
                   'N'
           END AS declineclaim_flag,
           SUM(ISNULL(de_claims.declined_claim_cnt, 0)) AS declineclaim_cnt,
           SUM(ISNULL(claim_declined_amount, 0.00)) AS declineclaim_amt,
           0 AS veh_purpose_cnt,
           --SUM(ISNULL(acc.exposure_level_accessory_type_count, 0)) AS accessory_type_cnt,
           0 AS accessory_type_cnt,
           --SUM(ISNULL(v_mods.exposure_level_modification_type_count, 0)) 
           0 AS modification_type_cnt,
           --SUM(ISNULL(att.exposure_level_attachment_type_count, 0)) 
           0 AS attachment_type_cnt,
           --SUM(ISNULL(yd.exposure_level_young_driver_count, 0)) 
           0 AS youngdriver_dob_cnt,
           --SUM(ISNULL(party.exposure_level_party_type_count, 0))
           0 AS party_type_cnt,
           ps.bound_flag,
           ps.quote_flag,
           ps.declined_flag,
           ps.referral_flag,
           CASE
               WHEN REPLACE(pc.prem_adjustment, ' ', '') = '' THEN
                   0.00
               ELSE
                   CAST(REPLACE(pc.prem_adjustment, ' ', '') AS MONEY)
           END AS prem_adjustment,
           CASE
               WHEN REPLACE(pc.comm_adjustment, ' ', '') = '' THEN
                   0.00
               ELSE
                   CAST(REPLACE(pc.comm_adjustment, ' ', '') AS MONEY)
           END AS comm_adjustment,
		   ROW_NUMBER() OVER (PARTITION BY p.policyDisplayId,o.renewal_count ORDER BY o.latest_endorsement ) AS rn
    FROM AW_SRC.socotra.perilModifications perM
        JOIN AW_SRC.socotra.perilCharacteristics perC
            ON perM.newPerilCharacteristicsLocator = perC.perilCharacteristicsLocator
        JOIN AW_SRC.socotra.exposureCharacteristics ec
            ON perC.exposureCharacteristicsLocator = ec.exposureCharacteristicLocator
        JOIN #original_policy_endorsements o
            ON perC.policyModificationLocator = o.modificationLocator
        JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyCharacteristicsLocator = o.policyCharacteristicsLocator
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = o.policyLocator
        JOIN AW_SRC.socotra.exposures e
            ON e.exposureLocator = ec.exposureLocator
        JOIN AW_SRC.socotra.perils per
            ON per.perilLocator = perM.perilLocator
        LEFT JOIN claim_history ch
            ON ch.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
        LEFT JOIN policy_decl pd
            ON pd.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
        LEFT JOIN AW_SRC.socotra.occupation oc
            ON oc.OccupationName = pc.occupation
        LEFT JOIN AW_SRC.socotra.vehicle_drivers_group vdg
            ON ec.exposureCharacteristicLocator = vdg.exposureCharacteristicsLocator
        LEFT JOIN declined_claims de_claims
            ON de_claims.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
        LEFT JOIN AW_SRC.socotra.v_policy_status ps
            ON ps.policy_id = p.policyDisplayId
        LEFT JOIN unique_pc upc
            ON upc.policyLocator = o.policyLocator
        LEFT JOIN unique_pc_1 upc1
            ON upc1.policyLocator = o.policyLocator
    WHERE 1 = 1
          --AND o.latest_endorsement = 1
          --AND perM.replacedPerilCharacteristicsLocator IS NULL
		  AND   perC.endTimestamp > CASE WHEN o.renewal_count >0 THEN o.renewal_effective_date ELSE o.policy_quote_date END
    GROUP BY CONCAT(LEFT(p.policyDisplayId, 47), '/', '0', CAST(o.renewal_count AS CHAR(1))),
             CASE
                 WHEN o.renewal_effective_date IS NULL THEN
                     pc.policyStartTimestamp
                 ELSE
                     o.renewal_effective_date
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.endTimestamp
                 ELSE
                     upc1.endTimestamp
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     UPPER(upc.insured)
                 ELSE
                     UPPER(upc1.insured)
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.address1
                 ELSE
                     upc1.address1
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.address2
                 ELSE
                     upc1.address2
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.suburb
                 ELSE
                     upc1.suburb
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.state
                 ELSE
                     upc1.state
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.postcode
                 ELSE
                     upc1.postcode
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.gnaf_id
                 ELSE
                     upc1.gnaf_id
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_id
                 ELSE
                     upc1.broker_id
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_firstname
                 ELSE
                     upc1.broker_firstname
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_lastname
                 ELSE
                     upc1.broker_lastname
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.holding_broker_q
                 ELSE
                     upc1.holding_broker_q
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_email
                 ELSE
                     upc1.broker_email
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_fax
                 ELSE
                     upc1.broker_fax
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_mobile
                 ELSE
                     upc1.broker_mobile
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.broker_phone
                 ELSE
                     upc1.broker_phone
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     UPPER(upc.holding_uw)
                 ELSE
                     upc1.holding_uw
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.itc_percentage
                 ELSE
                     upc1.itc_percentage
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     CASE
                         WHEN upc.stamp_exemption = 'No' THEN
                             'No'
                         WHEN upc.stamp_exemption = 'Yes' THEN
                             'Yes'
                         ELSE
                             NULL
                     END
                 ELSE
                     CASE
                         WHEN upc1.stamp_exemption = 'No' THEN
                             'No'
                         WHEN upc1.stamp_exemption = 'Yes' THEN
                             'Yes'
                         ELSE
                             NULL
                     END
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.fees
                 ELSE
                     upc1.fees
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.gross_fees
                 ELSE
                     upc1.gross_fees
             END,
             CASE
                 WHEN o.renewal_count = 0 THEN
                     upc.num_vehicles
                 ELSE
                     upc1.num_vehicles
             END,
             CASE
                 WHEN o.modificationName = 'modification.policy.withdraw' THEN
                     'Withdrawn'
                 WHEN o.modificationName = 'modification.policy.cancel' THEN
                     'Cancelled'
                 ELSE
                     'Bound'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_cancelled, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_bankruptcy, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_insolvency, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_criminal, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_civil, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_other, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_conviction, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_driverrestricted, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_driving, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             CASE
                 WHEN ISNULL(pd.cnt_insurance, 0) > 0 THEN
                     'Y'
                 ELSE
                     'N'
             END,
             ISNULL(pd.cnt_civil, 0),
             ISNULL(pd.cnt_cancelled, 0),
             ISNULL(pd.cnt_bankruptcy, 0),
             ISNULL(pd.cnt_insolvency, 0),
             ISNULL(pd.cnt_criminal, 0),
             ISNULL(pd.cnt_other, 0),
             ISNULL(pd.cnt_driverrestricted, 0),
             ISNULL(pd.cnt_driving, 0),
             ISNULL(pd.cnt_insurance, 0),
             CASE
                 WHEN ch.policy_id IS NULL THEN
                     'N'
                 ELSE
                     'Y'
             END,
             ISNULL(ch.clm_count_total, 0),
             CAST(ISNULL(ch.claim_amt_total, 0.00) AS MONEY),
             ISNULL(ch.clm_count_12_months, 0),
             CAST(ISNULL(ch.claim_amt_12_months, 0.00) AS MONEY),
             ISNULL(ch.clm_count_36_months, 0),
             CAST(ISNULL(ch.claim_amt_36_months, 0.00) AS MONEY),
             ISNULL(ch.clm_count_total_at_fault, 0),
             CAST(ISNULL(ch.claim_amt_total_at_fault, 0.00) AS MONEY),
             ISNULL(ch.clm_count_12_months_at_fault, 0),
             CAST(ISNULL(ch.claim_amt_12_months_at_fault, 0.00) AS MONEY),
             ISNULL(ch.clm_count_36_months_at_fault, 0),
             CAST(ISNULL(ch.claim_amt_36_months_at_fault, 0.00) AS MONEY),
             CASE
                 WHEN REPLACE(pc.prem_adjustment, ' ', '') = '' THEN
                     0.00
                 ELSE
                     CAST(REPLACE(pc.prem_adjustment, ' ', '') AS MONEY)
             END,
             CASE
                 WHEN REPLACE(pc.comm_adjustment, ' ', '') = '' THEN
                     0.00
                 ELSE
                     CAST(REPLACE(pc.comm_adjustment, ' ', '') AS MONEY)
             END,
             o.renewal_count,
             p.policyDisplayId,
             o.policy_quote_date,
             p.productName,
             oc.OccupationName,
             oc.OccupationCode,
             perC.premiumCurrency,
             ps.bound_flag,
             ps.quote_flag,
             ps.declined_flag,
             ps.referral_flag,
			 o.latest_endorsement
--pc.policyCharacteristicsLocator;
) AS a WHERE rn =1 ;
/*************END POLICY****************************/

/*************START VEHICLE****************************/
    ;
    WITH claim_history
    AS (SELECT summed_claims.policy_id,
               SUM(summed_claims.clm_count_total) AS clm_count_total,
               SUM(summed_claims.clm_count_12_months) AS clm_count_12_months,
               SUM(summed_claims.clm_count_36_months) AS clm_count_36_months,
               SUM(summed_claims.claim_amt_total) AS claim_amt_total,
               SUM(summed_claims.claim_amt_12_months) AS claim_amt_12_months,
               SUM(summed_claims.claim_amt_36_months) AS claim_amt_36_months,
               SUM(summed_claims.clm_count_total_at_fault) AS clm_count_total_at_fault,
               SUM(summed_claims.clm_count_12_months_at_fault) AS clm_count_12_months_at_fault,
               SUM(summed_claims.clm_count_36_months_at_fault) AS clm_count_36_months_at_fault,
               SUM(summed_claims.claim_amt_total_at_fault) AS claim_amt_total_at_fault,
               SUM(summed_claims.claim_amt_12_months_at_fault) AS claim_amt_12_months_at_fault,
               SUM(summed_claims.claim_amt_36_months_at_fault) AS claim_amt_36_months_at_fault,
               --summed_claims.driver_name,
               summed_claims.policyCharacteristicsLocator
        FROM
        (
            SELECT c.policy_id,
                   c.clm_count_total,
                   c.clm_count_12_months,
                   c.clm_count_36_months,
                   c.claim_amt_total,
                   c.claim_amt_12_months,
                   c.claim_amt_36_months,
                   c.clm_count_total_at_fault,
                   c.clm_count_12_months_at_fault,
                   c.clm_count_36_months_at_fault,
                   c.claim_amt_total_at_fault,
                   c.claim_amt_12_months_at_fault,
                   c.claim_amt_36_months_at_fault,
                   --c.driver_name,
                   --c.claim_fault,
                   --c.details_incident,
                   c.policyCharacteristicsLocator
            FROM
            (
                SELECT p.policyDisplayId AS policy_id,
                       'Y' AS claim_flag,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   ) THEN
                               1
                           ELSE
                               0
                       END AS clm_count_total_at_fault,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   )
                                AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                               1
                           ELSE
                               0
                       END AS clm_count_12_months_at_fault,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   )
                                AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                               1
                           ELSE
                               0
                       END AS clm_count_36_months_at_fault,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   ) THEN
                               CAST(b.claim_amount AS MONEY)
                           ELSE
                               0.00
                       END AS claim_amt_total_at_fault,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   )
                                AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                               CAST(b.claim_amount AS MONEY)
                           ELSE
                               0.00
                       END AS claim_amt_12_months_at_fault,
                       CASE
                           WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                     'Theft'
                                                   )
                                AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                               CAST(b.claim_amount AS MONEY)
                           ELSE
                               0.00
                       END AS claim_amt_36_months_at_fault,
                       1 AS clm_count_total,
                       CASE
                           WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                               1
                           ELSE
                               0
                       END AS clm_count_12_months,
                       CASE
                           WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                               1
                           ELSE
                               0
                       END AS clm_count_36_months,
                       CAST(b.claim_amount AS MONEY) AS claim_amt_total,
                       CASE
                           WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                               CAST(b.claim_amount AS MONEY)
                           ELSE
                               0.00
                       END AS claim_amt_12_months,
                       CASE
                           WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                               CAST(b.claim_amount AS MONEY)
                           ELSE
                               0.00
                       END AS claim_amt_36_months,
                       b.claim_driver AS driver_name,
                       --b.claim_fault AS claim_fault ,
                       --b.claim_desc AS details_incident ,
                       b.policyCharacteristicsLocator
                FROM socotra.claims_incurred_group b
                    LEFT JOIN socotra.policyCharacteristics pc
                        ON pc.policyCharacteristicsLocator = b.policyCharacteristicsLocator
                    LEFT JOIN socotra.policies p
                        ON p.policyLocator = pc.policyLocator
                WHERE pc.replacedTimestamp = '1900-01-01'
                      AND pc.broker_account != 'ALLIEDWBROK_PRDTEST'
                GROUP BY p.policyDisplayId,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     ) THEN
                                 CAST(b.claim_amount AS MONEY)
                             ELSE
                                 0.00
                         END,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     )
                                  AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                                 CAST(b.claim_amount AS MONEY)
                             ELSE
                                 0.00
                         END,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     )
                                  AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                                 CAST(b.claim_amount AS MONEY)
                             ELSE
                                 0.00
                         END,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     ) THEN
                                 1
                             ELSE
                                 0
                         END,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     )
                                  AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                                 1
                             ELSE
                                 0
                         END,
                         CASE
                             WHEN claim_fault NOT IN ( 'Third Party at Fault', 'Windscreen', 'Damage Whilst Parked',
                                                       'Theft'
                                                     )
                                  AND DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                                 1
                             ELSE
                                 0
                         END,
                         CASE
                             WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                                 1
                             ELSE
                                 0
                         END,
                         CASE
                             WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                                 1
                             ELSE
                                 0
                         END,
                         CAST(b.claim_amount AS MONEY),
                         CASE
                             WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 12 THEN
                                 CAST(b.claim_amount AS MONEY)
                             ELSE
                                 0.00
                         END,
                         CASE
                             WHEN DATEDIFF(MONTH, CAST(b.claim_loss_date AS DATE), p.originalContractStartTimestamp) <= 36 THEN
                                 CAST(b.claim_amount AS MONEY)
                             ELSE
                                 0.00
                         END,
                         b.claim_driver,
                         b.policyCharacteristicsLocator
            ) c
        ) AS summed_claims
        GROUP BY summed_claims.policy_id,
                 --summed_claims.driver_name,
                 summed_claims.policyCharacteristicsLocator),
         policy_decl
    AS (SELECT pivot_decl.policyCharacteristicsLocator,
               ISNULL(pivot_decl.civil, 0) AS cnt_civil,
               ISNULL(pivot_decl.cancelled, 0) AS cnt_cancelled,
               ISNULL(pivot_decl.bankrupt, 0) AS cnt_bankruptcy,
               ISNULL(pivot_decl.insolvent, 0) AS cnt_insolvency,
               ISNULL(pivot_decl.criminal, 0) AS cnt_criminal,
               ISNULL(pivot_decl.other, 0) AS cnt_other,
               ISNULL(pivot_decl.conviction, 0) AS cnt_conviction,
               ISNULL(pivot_decl.driverrestricted, 0) AS cnt_driverrestricted,
               ISNULL(pivot_decl.driving, 0) AS cnt_driving,
               ISNULL(pivot_decl.insurance, 0) AS cnt_insurance
        FROM
        (
            SELECT decl_m.policyCharacteristicsLocator,
                   decl_m.decl_type,
                   COUNT(decl_m.Id) AS decl_cnt
            FROM
            (
                SELECT p.policyCharacteristicsLocator,
                       decl.decl_type,
                       decl.Id,
                       RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
                FROM AW_SRC.socotra.policyCharacteristics pc WITH (NOLOCK)
                    LEFT JOIN
                    (
                        SELECT groupLocator AS Id,
                               'civil' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.civil_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'cancelled' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.imposed_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'bankrupt' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.bankrupt_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'insolvent' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.insolvent_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'criminal' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.criminal_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'other' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.other_disclosure_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'conviction' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.driver_alcohol_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'driverrestricted' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.driver_restricted_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'driving' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.driver_traffic_group WITH (NOLOCK)
                        UNION ALL
                        SELECT groupLocator AS Id,
                               'insurance' AS decl_type,
                               policyCharacteristicsLocator
                        FROM AW_SRC.socotra.driver_refused_group WITH (NOLOCK)
                    ) decl
                        ON decl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
                    INNER JOIN #original_policy_endorsements p
                        ON p.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
                WHERE pc.replacedTimestamp = '1900-01-01 00:00:00.000'
            ) decl_m
            WHERE decl_m.is_current = 1
            GROUP BY decl_m.policyCharacteristicsLocator,
                     decl_m.decl_type
        ) AS decl_list
        PIVOT
        (
            MAX(decl_list.decl_cnt)
            FOR decl_type IN ([civil], [cancelled], [bankrupt], [insolvent], [criminal], [other], [conviction],
                              [driverrestricted], [driving], [insurance]
                             )
        ) AS pivot_decl),
         accessories
    AS (SELECT policyLocator,
               exposureCharacteristicsLocator,
               SUM(sum_insured) AS sum_insured,
               COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, accessory_type)) AS exposure_level_accessory_type_count,
               COUNT(DISTINCT CONCAT(policyLocator, accessory_type)) AS policy_level_accessory_type_count
        FROM AW_SRC.socotra.vehicle_accessories_group
        GROUP BY policyLocator,
                 exposureCharacteristicsLocator),
         attachments
    AS (SELECT policyLocator,
               exposureCharacteristicsLocator,
               SUM(sum_insured) AS sum_insured,
               COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, attachment_type)) AS exposure_level_attachment_type_count,
               COUNT(DISTINCT CONCAT(policyLocator, attachment_type)) AS policy_level_attachment_type_count
        FROM AW_SRC.socotra.vehicle_attachments_group
        GROUP BY policyLocator,
                 exposureCharacteristicsLocator),
         vehicle_modificiations
    AS (SELECT policyLocator,
               exposureCharacteristicsLocator,
               SUM(sum_insured) AS sum_insured,
               COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, modification_type)) AS exposure_level_modification_type_count,
               COUNT(DISTINCT CONCAT(policyLocator, modification_type)) AS policy_level_modification_type_count
        FROM AW_SRC.socotra.vehicle_modifications_group
        GROUP BY policyLocator,
                 exposureCharacteristicsLocator),
         quote_dates
    AS (SELECT policyLocator,
               createdTimestamp AS original_policy_quote_date
        FROM AW_SRC.socotra.modifications
        WHERE modificationNumber = 0),
         parties
    AS (SELECT policyLocator,
               exposureCharacteristicsLocator,
               COUNT(DISTINCT CONCAT(exposureCharacteristicsLocator, financing_type)) AS exposure_level_party_type_count,
               COUNT(DISTINCT CONCAT(policyLocator, financing_type)) AS policy_level_party_type_count
        FROM AW_SRC.socotra.vehicle_interested_parties_group
        GROUP BY policyLocator,
                 exposureCharacteristicsLocator),
         renewal_list
    AS (SELECT policyLocator,
               COUNT(DISTINCT modificationNumber) AS renewal_count,
               MAX(createdTimestamp) AS latest_quote_date_used_for_renewal
        FROM AW_SRC.socotra.modifications
        WHERE 1 = 1
              AND modificationName = 'modification.policy.renew'
        GROUP BY policyLocator),
         driving
    AS (SELECT DISTINCT
               a.policyLocator,
               a.driving_cnt
        FROM
        (
            SELECT dtg.policyLocator,
                   dtg.policyCharacteristicsLocator,
                   COUNT(DISTINCT CONCAT(driver_traffic_desc, driver_traffic_date, driver_traffic_name)) AS driving_cnt
            FROM AW_SRC.socotra.driver_traffic_group dtg
                JOIN AW_SRC.socotra.policyCharacteristics pchar
                    ON pchar.policyCharacteristicsLocator = dtg.policyCharacteristicsLocator
            GROUP BY dtg.policyLocator,
                     dtg.policyCharacteristicsLocator
        ) AS a ),
         declined_claims
    AS (SELECT policyCharacteristicsLocator,
               COUNT(DISTINCT
                        CONCAT(
                                  claim_declined_loss_date,
                                  claim_declined_amount,
                                  claim_declined_driver,
                                  claim_declined_desc
                              )
                    ) AS declined_claim_cnt,
               SUM(CAST(claim_declined_amount AS MONEY)) AS claim_declined_amount
        FROM AW_SRC.socotra.claims_declined_group
        GROUP BY policyCharacteristicsLocator),
         x
    AS (SELECT sv.vehicleId,
               accessory_type_cnt = ISNULL(veh_acc.accessory_type_cnt, 0),
               accessory_type_flag_1 = CASE
                                           WHEN ISNULL(veh_acc.accessory_type_cnt, 0) > 0 THEN
                                               'Y'
                                           ELSE
                                               'N'
                                       END,
               accessory_type_1 = veh_acc.accessory_type_1,
               accessory_type_2 = veh_acc.accessory_type_2,
               accessory_type_3 = veh_acc.accessory_type_3,
               accessory_type_4 = veh_acc.accessory_type_4,
               accessory_type_5 = veh_acc.accessory_type_5,
               accessory_type_6 = veh_acc.accessory_type_6,
               accessory_type_7 = veh_acc.accessory_type_7,
               accessory_type_8 = veh_acc.accessory_type_8,
               accessory_type_9 = veh_acc.accessory_type_9,
               accessory_type_10 = veh_acc.accessory_type_10,
               accessory_type_11 = veh_acc.accessory_type_11,
               accessory_type_12 = veh_acc.accessory_type_12,
               accessory_type_13 = veh_acc.accessory_type_13,
               accessory_type_14 = veh_acc.accessory_type_14,
               accessory_type_15 = veh_acc.accessory_type_15,
               accessory_type_16 = veh_acc.accessory_type_16,
               accessory_type_17 = veh_acc.accessory_type_17,
               accessory_si_1 = veh_acc.accessory_si_1,
               accessory_si_2 = veh_acc.accessory_si_2,
               accessory_si_3 = veh_acc.accessory_si_3,
               accessory_si_4 = veh_acc.accessory_si_4,
               accessory_si_5 = veh_acc.accessory_si_5,
               accessory_si_6 = veh_acc.accessory_si_6,
               accessory_si_7 = veh_acc.accessory_si_7,
               accessory_si_8 = veh_acc.accessory_si_8,
               accessory_si_9 = veh_acc.accessory_si_9,
               accessory_si_10 = veh_acc.accessory_si_10,
               accessory_si_11 = veh_acc.accessory_si_11,
               accessory_si_12 = veh_acc.accessory_si_12,
               accessory_si_13 = veh_acc.accessory_si_13,
               accessory_si_14 = veh_acc.accessory_si_14,
               accessory_si_15 = veh_acc.accessory_si_15,
               accessory_si_16 = veh_acc.accessory_si_16,
               accessory_si_17 = veh_acc.accessory_si_17,
               modification_type_cnt = ISNULL(veh_mod.modification_type_cnt, 0),
               modification_type_flag_1 = CASE
                                              WHEN ISNULL(veh_mod.modification_type_cnt, 0) > 0 THEN
                                                  'Y'
                                              ELSE
                                                  'N'
                                          END,
               modification_type_1 = veh_mod.modification_type_1,
               modification_type_2 = veh_mod.modification_type_2,
               modification_type_3 = veh_mod.modification_type_3,
               modification_type_4 = veh_mod.modification_type_4,
               modification_type_5 = veh_mod.modification_type_5,
               modification_type_6 = veh_mod.modification_type_6,
               modification_type_7 = veh_mod.modification_type_7,
               modification_type_8 = veh_mod.modification_type_8,
               modification_type_9 = veh_mod.modification_type_9,
               modification_type_10 = veh_mod.modification_type_10,
               modification_type_11 = veh_mod.modification_type_11,
               modification_type_12 = veh_mod.modification_type_12,
               modification_type_13 = veh_mod.modification_type_13,
               modification_type_14 = veh_mod.modification_type_14,
               modification_type_15 = veh_mod.modification_type_15,
               modification_type_16 = veh_mod.modification_type_16,
               modification_type_17 = veh_mod.modification_type_17,
               modification_si_1 = veh_mod.modification_si_1,
               modification_si_2 = veh_mod.modification_si_2,
               modification_si_3 = veh_mod.modification_si_3,
               modification_si_4 = veh_mod.modification_si_4,
               modification_si_5 = veh_mod.modification_si_5,
               modification_si_6 = veh_mod.modification_si_6,
               modification_si_7 = veh_mod.modification_si_7,
               modification_si_8 = veh_mod.modification_si_8,
               modification_si_9 = veh_mod.modification_si_9,
               modification_si_10 = veh_mod.modification_si_10,
               modification_si_11 = veh_mod.modification_si_11,
               modification_si_12 = veh_mod.modification_si_12,
               modification_si_13 = veh_mod.modification_si_13,
               modification_si_14 = veh_mod.modification_si_14,
               modification_si_15 = veh_mod.modification_si_15,
               modification_si_16 = veh_mod.modification_si_16,
               modification_si_17 = veh_mod.modification_si_17,
               attachment_type_cnt = ISNULL(veh_att.attachment_type_cnt, 0),
               attachment_type_flag_1 = CASE
                                            WHEN ISNULL(veh_att.attachment_type_cnt, 0) > 0 THEN
                                                'Y'
                                            ELSE
                                                'N'
                                        END,
               attachment_type_1 = veh_att.attachment_type_1,
               attachment_type_2 = veh_att.attachment_type_2,
               attachment_type_3 = veh_att.attachment_type_3,
               attachment_type_4 = veh_att.attachment_type_4,
               attachment_type_5 = veh_att.attachment_type_5,
               attachment_type_6 = veh_att.attachment_type_6,
               attachment_type_7 = veh_att.attachment_type_7,
               attachment_type_8 = veh_att.attachment_type_8,
               attachment_type_9 = veh_att.attachment_type_9,
               attachment_type_10 = veh_att.attachment_type_10,
               attachment_type_11 = veh_att.attachment_type_11,
               attachment_type_12 = veh_att.attachment_type_12,
               attachment_type_13 = veh_att.attachment_type_13,
               attachment_type_14 = veh_att.attachment_type_14,
               attachment_type_15 = veh_att.attachment_type_15,
               attachment_type_16 = veh_att.attachment_type_16,
               attachment_type_17 = veh_att.attachment_type_17,
               attachment_si_1 = veh_att.attachment_si_1,
               attachment_si_2 = veh_att.attachment_si_2,
               attachment_si_3 = veh_att.attachment_si_3,
               attachment_si_4 = veh_att.attachment_si_4,
               attachment_si_5 = veh_att.attachment_si_5,
               attachment_si_6 = veh_att.attachment_si_6,
               attachment_si_7 = veh_att.attachment_si_7,
               attachment_si_8 = veh_att.attachment_si_8,
               attachment_si_9 = veh_att.attachment_si_9,
               attachment_si_10 = veh_att.attachment_si_10,
               attachment_si_11 = veh_att.attachment_si_11,
               attachment_si_12 = veh_att.attachment_si_12,
               attachment_si_13 = veh_att.attachment_si_13,
               attachment_si_14 = veh_att.attachment_si_14,
               attachment_si_15 = veh_att.attachment_si_15,
               attachment_si_16 = veh_att.attachment_si_16,
               attachment_si_17 = veh_att.attachment_si_17,
               youngdriver_DOB_cnt = ISNULL(veh_you.youngdriver_cnt, 0),
               youngdriver_DOB_flag_1 = CASE
                                            WHEN ISNULL(veh_you.youngdriver_cnt, 0) > 0 THEN
                                                'Y'
                                            ELSE
                                                'N'
                                        END,
               youngdriver_DOB_1 = veh_you.youngdriver_DOB_1,
               youngdriver_DOB_2 = veh_you.youngdriver_DOB_2,
               youngdriver_DOB_3 = veh_you.youngdriver_DOB_3,
               youngdriver_DOB_4 = veh_you.youngdriver_DOB_4,
               youngdriver_DOB_5 = veh_you.youngdriver_DOB_5,
               youngdriver_DOB_6 = veh_you.youngdriver_DOB_6,
               youngdriver_DOB_7 = veh_you.youngdriver_DOB_7,
               youngdriver_DOB_8 = veh_you.youngdriver_DOB_8,
               youngdriver_DOB_9 = veh_you.youngdriver_DOB_9,
               youngdriver_DOB_10 = veh_you.youngdriver_DOB_10,
               youngdriver_DOB_11 = veh_you.youngdriver_DOB_11,
               youngdriver_DOB_12 = veh_you.youngdriver_DOB_12,
               youngdriver_DOB_13 = veh_you.youngdriver_DOB_13,
               youngdriver_DOB_14 = veh_you.youngdriver_DOB_14,
               youngdriver_DOB_15 = veh_you.youngdriver_DOB_15,
               youngdriver_DOB_16 = veh_you.youngdriver_DOB_16,
               youngdriver_DOB_17 = veh_you.youngdriver_DOB_17,
               youngdriver_AgeObtain_1 = veh_you.youngdriver_AgeObtain_1,
               youngdriver_AgeObtain_2 = veh_you.youngdriver_AgeObtain_2,
               youngdriver_AgeObtain_3 = veh_you.youngdriver_AgeObtain_3,
               youngdriver_AgeObtain_4 = veh_you.youngdriver_AgeObtain_4,
               youngdriver_AgeObtain_5 = veh_you.youngdriver_AgeObtain_5,
               youngdriver_AgeObtain_6 = veh_you.youngdriver_AgeObtain_6,
               youngdriver_AgeObtain_7 = veh_you.youngdriver_AgeObtain_7,
               youngdriver_AgeObtain_8 = veh_you.youngdriver_AgeObtain_8,
               youngdriver_AgeObtain_9 = veh_you.youngdriver_AgeObtain_9,
               youngdriver_AgeObtain_10 = veh_you.youngdriver_AgeObtain_10,
               youngdriver_AgeObtain_11 = veh_you.youngdriver_AgeObtain_11,
               youngdriver_AgeObtain_12 = veh_you.youngdriver_AgeObtain_12,
               youngdriver_AgeObtain_13 = veh_you.youngdriver_AgeObtain_13,
               youngdriver_AgeObtain_14 = veh_you.youngdriver_AgeObtain_14,
               youngdriver_AgeObtain_15 = veh_you.youngdriver_AgeObtain_15,
               youngdriver_AgeObtain_16 = veh_you.youngdriver_AgeObtain_16,
               youngdriver_AgeObtain_17 = veh_you.youngdriver_AgeObtain_17,
               party_type_cnt = ISNULL(veh_par.party_type_cnt, 0),
               party_type_flag_1 = CASE
                                       WHEN ISNULL(veh_par.party_type_cnt, 0) > 0 THEN
                                           'Y'
                                       ELSE
                                           'N'
                                   END,
               party_type_1 = veh_par.party_type_1,
               party_type_2 = veh_par.party_type_2,
               party_type_3 = veh_par.party_type_3,
               party_type_4 = veh_par.party_type_4,
               party_type_5 = veh_par.party_type_5,
               party_type_6 = veh_par.party_type_6,
               party_type_7 = veh_par.party_type_7,
               party_type_8 = veh_par.party_type_8,
               party_type_9 = veh_par.party_type_9,
               party_type_10 = veh_par.party_type_10,
               party_type_11 = veh_par.party_type_11,
               party_type_12 = veh_par.party_type_12,
               party_type_13 = veh_par.party_type_13,
               party_type_14 = veh_par.party_type_14,
               party_type_15 = veh_par.party_type_15,
               party_type_16 = veh_par.party_type_16,
               party_type_17 = veh_par.party_type_17,
               veh_purpose_cnt = ISNULL(veh_pur.purpose_cnt, 0),
               veh_Purpose_1 = veh_pur.Purpose_1,
               veh_Purpose_2 = veh_pur.Purpose_2,
               veh_Purpose_3 = veh_pur.Purpose_3,
               veh_Purpose_4 = veh_pur.Purpose_4,
               veh_Purpose_5 = veh_pur.Purpose_5,
               veh_Purpose_6 = veh_pur.Purpose_6,
               veh_Purpose_7 = veh_pur.Purpose_7,
               veh_Purpose_8 = veh_pur.Purpose_8,
               veh_Purpose_9 = veh_pur.Purpose_9,
               veh_Purpose_10 = veh_pur.Purpose_10,
               veh_Purpose_11 = veh_pur.Purpose_11,
               veh_Purpose_12 = veh_pur.Purpose_12,
               veh_Purpose_13 = veh_pur.Purpose_13,
               veh_Purpose_14 = veh_pur.Purpose_14,
               veh_Purpose_15 = veh_pur.Purpose_15,
               veh_Purpose_16 = veh_pur.Purpose_16,
               veh_Purpose_17 = veh_pur.Purpose_17,
               accessory_si = ISNULL(veh_acc.accessory_si_total, 0),
               modification_si = ISNULL(veh_mod.modification_si_total, 0),
               attachments_si = ISNULL(veh_att.attachment_si_total, 0)
        FROM AW_SRC.socotra.exposures sv
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_accessories veh_acc
                ON veh_acc.vehicle_id = sv.vehicleId
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_modifications veh_mod
                ON veh_mod.vehicle_id = sv.vehicleId
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_attachments veh_att
                ON veh_att.vehicle_id = sv.vehicleId
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_youngdriver veh_you
                ON veh_you.vehicle_id = sv.vehicleId
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_party veh_par
                ON veh_par.vehicle_id = sv.vehicleId
            LEFT JOIN AW_SRC.socotra.v_summary_vehicle_purpose veh_pur
                ON veh_pur.vehicle_id = sv.vehicleId

         ),
         unique_pc
    AS (SELECT pchar.*
        FROM AW_SRC.socotra.policyCharacteristics pchar
            JOIN #original_policy_endorsements orig
                ON orig.policyCharacteristicsLocator = pchar.policyCharacteristicsLocator
        WHERE orig.latest_endorsement = 1
              AND orig.renewal_count = 0)
    INSERT INTO #vehicles (
	    policy_id,
	    vehicle_id,
	    exposurename,
	    veh_year,
	    veh_make,
	    veh_model,
	    veh_variant,
	    veh_desc,
	    nvic2,
	    veh_usage_1,
	    veh_address_1,
	    veh_address_2,
	    cover_type_1,
	    si_type_1,
	    sum_insured_1,
	    excess_type_1,
	    excess_amt_1,
	    ncb_level_1,
	    downtime,
	    downtimedeferment,
	    DowntimeIndemnityPeriod,
	    DowntimeIndemnityRate,
	    driver,
	    gg_highvalue,
	    gg_kerbweight,
	    gg_lowvalue,
	    lattitude,
	    longitude,
	    MainDriverDob,
	    veh_class_1,
	    veh_radius_1,
	    vin,
	    veh_suburb_1,
	    veh_postcode_1,
	    veh_state_1,
	    veh_registration,
	    veh_notes,
	    maindriver_yob_1,
	    vehicle_cnt,
	    mechanical_flag_1,
	    registered_flag_1,
	    rust_flag_1,
	    hirecar_flag_1,
	    disability_flag_1,
	    CreatedTimestamp,
	    commercial_premium_vehicle,
	    technical_premium_vehicle,
	    deductible,
	    cancellation_flag,
	    bankruptcy_flag,
	    insolvency_flag,
	    criminal_flag,
	    civil_flag,
	    other_flag,
	    influence_flag,
	    suspension_flag,
	    driving_flag,
	    declineinsurance_flag,
	    cancellation_cnt,
	    bankruptcy_cnt,
	    insolvency_cnt,
	    criminal_cnt,
	    civil_cnt,
	    other_cnt,
	    influence_cnt,
	    suspension_cnt,
	    driving_cnt,
	    declineinsurance_cnt,
	    fileclaim_flag,
	    fileclaim_cnt,
	    fileclaim_amt,
	    fileclaim_cnt_12,
	    fileclaim_amt_12,
	    fileclaim_cnt_36,
	    fileclaim_amt_36,
	    fileclaim_cnt_nws,
	    fileclaim_amt_nws,
	    fileclaim_cnt_12_nws,
	    fileclaim_amt_12_nws,
	    fileclaim_cnt_36_nws,
	    fileclaim_amt_36_nws,
	    declineclaim_flag,
	    declineclaim_cnt,
	    declineclaim_amt,
	    commercial_premium_policy,
	    technical_premium_policy,
	    accessory_type_cnt,
	    accessory_type_flag_1,
	    accessory_type_1,
	    accessory_type_2,
	    accessory_type_3,
	    accessory_type_4,
	    accessory_type_5,
	    accessory_type_6,
	    accessory_type_7,
	    accessory_type_8,
	    accessory_type_9,
	    accessory_type_10,
	    accessory_type_11,
	    accessory_type_12,
	    accessory_type_13,
	    accessory_type_14,
	    accessory_type_15,
	    accessory_type_16,
	    accessory_type_17,
	    accessory_si_1,
	    accessory_si_2,
	    accessory_si_3,
	    accessory_si_4,
	    accessory_si_5,
	    accessory_si_6,
	    accessory_si_7,
	    accessory_si_8,
	    accessory_si_9,
	    accessory_si_10,
	    accessory_si_11,
	    accessory_si_12,
	    accessory_si_13,
	    accessory_si_14,
	    accessory_si_15,
	    accessory_si_16,
	    accessory_si_17,
	    modification_type_cnt,
	    modification_type_flag_1,
	    modification_type_1,
	    modification_type_2,
	    modification_type_3,
	    modification_type_4,
	    modification_type_5,
	    modification_type_6,
	    modification_type_7,
	    modification_type_8,
	    modification_type_9,
	    modification_type_10,
	    modification_type_11,
	    modification_type_12,
	    modification_type_13,
	    modification_type_14,
	    modification_type_15,
	    modification_type_16,
	    modification_type_17,
	    modification_si_1,
	    modification_si_2,
	    modification_si_3,
	    modification_si_4,
	    modification_si_5,
	    modification_si_6,
	    modification_si_7,
	    modification_si_8,
	    modification_si_9,
	    modification_si_10,
	    modification_si_11,
	    modification_si_12,
	    modification_si_13,
	    modification_si_14,
	    modification_si_15,
	    modification_si_16,
	    modification_si_17,
	    attachment_type_cnt,
	    attachment_type_flag_1,
	    attachment_type_1,
	    attachment_type_2,
	    attachment_type_3,
	    attachment_type_4,
	    attachment_type_5,
	    attachment_type_6,
	    attachment_type_7,
	    attachment_type_8,
	    attachment_type_9,
	    attachment_type_10,
	    attachment_type_11,
	    attachment_type_12,
	    attachment_type_13,
	    attachment_type_14,
	    attachment_type_15,
	    attachment_type_16,
	    attachment_type_17,
	    attachment_si_1,
	    attachment_si_2,
	    attachment_si_3,
	    attachment_si_4,
	    attachment_si_5,
	    attachment_si_6,
	    attachment_si_7,
	    attachment_si_8,
	    attachment_si_9,
	    attachment_si_10,
	    attachment_si_11,
	    attachment_si_12,
	    attachment_si_13,
	    attachment_si_14,
	    attachment_si_15,
	    attachment_si_16,
	    attachment_si_17,
	    youngdriver_DOB_cnt,
	    youngdriver_DOB_flag_1,
	    youngdriver_DOB_1,
	    youngdriver_DOB_2,
	    youngdriver_DOB_3,
	    youngdriver_DOB_4,
	    youngdriver_DOB_5,
	    youngdriver_DOB_6,
	    youngdriver_DOB_7,
	    youngdriver_DOB_8,
	    youngdriver_DOB_9,
	    youngdriver_DOB_10,
	    youngdriver_DOB_11,
	    youngdriver_DOB_12,
	    youngdriver_DOB_13,
	    youngdriver_DOB_14,
	    youngdriver_DOB_15,
	    youngdriver_DOB_16,
	    youngdriver_DOB_17,
	    youngdriver_AgeObtain_1,
	    youngdriver_AgeObtain_2,
	    youngdriver_AgeObtain_3,
	    youngdriver_AgeObtain_4,
	    youngdriver_AgeObtain_5,
	    youngdriver_AgeObtain_6,
	    youngdriver_AgeObtain_7,
	    youngdriver_AgeObtain_8,
	    youngdriver_AgeObtain_9,
	    youngdriver_AgeObtain_10,
	    youngdriver_AgeObtain_11,
	    youngdriver_AgeObtain_12,
	    youngdriver_AgeObtain_13,
	    youngdriver_AgeObtain_14,
	    youngdriver_AgeObtain_15,
	    youngdriver_AgeObtain_16,
	    youngdriver_AgeObtain_17,
	    party_type_cnt,
	    party_type_flag_1,
	    party_type_1,
	    party_type_2,
	    party_type_3,
	    party_type_4,
	    party_type_5,
	    party_type_6,
	    party_type_7,
	    party_type_8,
	    party_type_9,
	    party_type_10,
	    party_type_11,
	    party_type_12,
	    party_type_13,
	    party_type_14,
	    party_type_15,
	    party_type_16,
	    party_type_17,
	    veh_purpose_cnt,
	    veh_Purpose_1,
	    veh_Purpose_2,
	    veh_Purpose_3,
	    veh_Purpose_4,
	    veh_Purpose_5,
	    veh_Purpose_6,
	    veh_Purpose_7,
	    veh_Purpose_8,
	    veh_Purpose_9,
	    veh_Purpose_10,
	    veh_Purpose_11,
	    veh_Purpose_12,
	    veh_Purpose_13,
	    veh_Purpose_14,
	    veh_Purpose_15,
	    veh_Purpose_16,
	    veh_Purpose_17,
	    bound_flag,
	    quote_flag,
	    declined_flag,
	    referral_flag,
	    accessory_si,
	    modification_si,
	    attachments_si,
	    policy_id_ren_cnt,
	    renewal_count,
	    coverage_start_date,
	    coverage_end_date
	)
	SELECT 
	    policy_id,
	    vehicle_id,
	    exposurename,
	    veh_year,
	    veh_make,
	    veh_model,
	    veh_variant,
	    veh_desc,
	    nvic2,
	    veh_usage_1,
	    veh_address_1,
	    veh_address_2,
	    cover_type_1,
	    si_type_1,
	    sum_insured_1,
	    excess_type_1,
	    excess_amt_1,
	    ncb_level_1,
	    downtime,
	    downtimedeferment,
	    DowntimeIndemnityPeriod,
	    DowntimeIndemnityRate,
	    driver,
	    gg_highvalue,
	    gg_kerbweight,
	    gg_lowvalue,
	    lattitude,
	    longitude,
	    MainDriverDob,
	    veh_class_1,
	    veh_radius_1,
	    vin,
	    veh_suburb_1,
	    veh_postcode_1,
	    veh_state_1,
	    veh_registration,
	    veh_notes,
	    maindriver_yob_1,
	    vehicle_cnt,
	    mechanical_flag_1,
	    registered_flag_1,
	    rust_flag_1,
	    hirecar_flag_1,
	    disability_flag_1,
	    CreatedTimestamp,
	    commercial_premium_vehicle,
	    technical_premium_vehicle,
	    deductible,
	    cancellation_flag,
	    bankruptcy_flag,
	    insolvency_flag,
	    criminal_flag,
	    civil_flag,
	    other_flag,
	    influence_flag,
	    suspension_flag,
	    driving_flag,
	    declineinsurance_flag,
	    cancellation_cnt,
	    bankruptcy_cnt,
	    insolvency_cnt,
	    criminal_cnt,
	    civil_cnt,
	    other_cnt,
	    influence_cnt,
	    suspension_cnt,
	    driving_cnt,
	    declineinsurance_cnt,
	    fileclaim_flag,
	    fileclaim_cnt,
	    fileclaim_amt,
	    fileclaim_cnt_12,
	    fileclaim_amt_12,
	    fileclaim_cnt_36,
	    fileclaim_amt_36,
	    fileclaim_cnt_nws,
	    fileclaim_amt_nws,
	    fileclaim_cnt_12_nws,
	    fileclaim_amt_12_nws,
	    fileclaim_cnt_36_nws,
	    fileclaim_amt_36_nws,
	    declineclaim_flag,
	    declineclaim_cnt,
	    declineclaim_amt,
	    commercial_premium_policy,
	    technical_premium_policy,
	    accessory_type_cnt,
	    accessory_type_flag_1,
	    accessory_type_1,
	    accessory_type_2,
	    accessory_type_3,
	    accessory_type_4,
	    accessory_type_5,
	    accessory_type_6,
	    accessory_type_7,
	    accessory_type_8,
	    accessory_type_9,
	    accessory_type_10,
	    accessory_type_11,
	    accessory_type_12,
	    accessory_type_13,
	    accessory_type_14,
	    accessory_type_15,
	    accessory_type_16,
	    accessory_type_17,
	    accessory_si_1,
	    accessory_si_2,
	    accessory_si_3,
	    accessory_si_4,
	    accessory_si_5,
	    accessory_si_6,
	    accessory_si_7,
	    accessory_si_8,
	    accessory_si_9,
	    accessory_si_10,
	    accessory_si_11,
	    accessory_si_12,
	    accessory_si_13,
	    accessory_si_14,
	    accessory_si_15,
	    accessory_si_16,
	    accessory_si_17,
	    modification_type_cnt,
	    modification_type_flag_1,
	    modification_type_1,
	    modification_type_2,
	    modification_type_3,
	    modification_type_4,
	    modification_type_5,
	    modification_type_6,
	    modification_type_7,
	    modification_type_8,
	    modification_type_9,
	    modification_type_10,
	    modification_type_11,
	    modification_type_12,
	    modification_type_13,
	    modification_type_14,
	    modification_type_15,
	    modification_type_16,
	    modification_type_17,
	    modification_si_1,
	    modification_si_2,
	    modification_si_3,
	    modification_si_4,
	    modification_si_5,
	    modification_si_6,
	    modification_si_7,
	    modification_si_8,
	    modification_si_9,
	    modification_si_10,
	    modification_si_11,
	    modification_si_12,
	    modification_si_13,
	    modification_si_14,
	    modification_si_15,
	    modification_si_16,
	    modification_si_17,
	    attachment_type_cnt,
	    attachment_type_flag_1,
	    attachment_type_1,
	    attachment_type_2,
	    attachment_type_3,
	    attachment_type_4,
	    attachment_type_5,
	    attachment_type_6,
	    attachment_type_7,
	    attachment_type_8,
	    attachment_type_9,
	    attachment_type_10,
	    attachment_type_11,
	    attachment_type_12,
	    attachment_type_13,
	    attachment_type_14,
	    attachment_type_15,
	    attachment_type_16,
	    attachment_type_17,
	    attachment_si_1,
	    attachment_si_2,
	    attachment_si_3,
	    attachment_si_4,
	    attachment_si_5,
	    attachment_si_6,
	    attachment_si_7,
	    attachment_si_8,
	    attachment_si_9,
	    attachment_si_10,
	    attachment_si_11,
	    attachment_si_12,
	    attachment_si_13,
	    attachment_si_14,
	    attachment_si_15,
	    attachment_si_16,
	    attachment_si_17,
	    youngdriver_DOB_cnt,
	    youngdriver_DOB_flag_1,
	    youngdriver_DOB_1,
	    youngdriver_DOB_2,
	    youngdriver_DOB_3,
	    youngdriver_DOB_4,
	    youngdriver_DOB_5,
	    youngdriver_DOB_6,
	    youngdriver_DOB_7,
	    youngdriver_DOB_8,
	    youngdriver_DOB_9,
	    youngdriver_DOB_10,
	    youngdriver_DOB_11,
	    youngdriver_DOB_12,
	    youngdriver_DOB_13,
	    youngdriver_DOB_14,
	    youngdriver_DOB_15,
	    youngdriver_DOB_16,
	    youngdriver_DOB_17,
	    youngdriver_AgeObtain_1,
	    youngdriver_AgeObtain_2,
	    youngdriver_AgeObtain_3,
	    youngdriver_AgeObtain_4,
	    youngdriver_AgeObtain_5,
	    youngdriver_AgeObtain_6,
	    youngdriver_AgeObtain_7,
	    youngdriver_AgeObtain_8,
	    youngdriver_AgeObtain_9,
	    youngdriver_AgeObtain_10,
	    youngdriver_AgeObtain_11,
	    youngdriver_AgeObtain_12,
	    youngdriver_AgeObtain_13,
	    youngdriver_AgeObtain_14,
	    youngdriver_AgeObtain_15,
	    youngdriver_AgeObtain_16,
	    youngdriver_AgeObtain_17,
	    party_type_cnt,
	    party_type_flag_1,
	    party_type_1,
	    party_type_2,
	    party_type_3,
	    party_type_4,
	    party_type_5,
	    party_type_6,
	    party_type_7,
	    party_type_8,
	    party_type_9,
	    party_type_10,
	    party_type_11,
	    party_type_12,
	    party_type_13,
	    party_type_14,
	    party_type_15,
	    party_type_16,
	    party_type_17,
	    veh_purpose_cnt,
	    veh_Purpose_1,
	    veh_Purpose_2,
	    veh_Purpose_3,
	    veh_Purpose_4,
	    veh_Purpose_5,
	    veh_Purpose_6,
	    veh_Purpose_7,
	    veh_Purpose_8,
	    veh_Purpose_9,
	    veh_Purpose_10,
	    veh_Purpose_11,
	    veh_Purpose_12,
	    veh_Purpose_13,
	    veh_Purpose_14,
	    veh_Purpose_15,
	    veh_Purpose_16,
	    veh_Purpose_17,
	    bound_flag,
	    quote_flag,
	    declined_flag,
	    referral_flag,
	    accessory_si,
	    modification_si,
	    attachments_si,
	    policy_id_ren_cnt,
	    renewal_count,
	    coverage_start_date,
	    coverage_end_date
	FROM (
    SELECT CONCAT(p.policyDisplayId, '/', '0', CAST(o.renewal_count AS CHAR(1))) AS policy_id_ren_cnt,
           o.renewal_count,
           p.policyDisplayId AS policy_id,
           e.vehicleId AS vehicle_id,
           e.exposureName AS exposurename,
           CASE
                                                                              WHEN ec.vehicle_year = '2019-01-01' THEN
                                                                                  2019
                                                                              WHEN ec.vehicle_year = '2018-01-01' THEN
                                                                                  2018
                                                                              ELSE
                                                                                  CAST(ec.vehicle_year AS INT)
                                                                          END AS veh_year,
           UPPER(ec.vehicle_make) AS veh_make,
           UPPER(ec.vehicle_model) AS veh_model,
           UPPER(ec.vehicle_variant) AS veh_variant,
           UPPER(ec.vehicle_desc) AS veh_desc,
           ec.nvic AS nvic2,
           ec.priv_bus AS veh_usage_1,
           UPPER(ec.address1) AS veh_address_1,
           NULL AS veh_address_2,
           ec.cover AS cover_type_1,
           ec.si_type AS si_type_1,
           CASE
               WHEN ec.si_type = 'Market Value'
                    AND REPLACE(ec.gg_low_value, ' ', '') = '' THEN
                   '0.00'
               WHEN ec.si_type = 'Market Value'
           --AND ISNUMERIC(gg_low_value) = 1 
           THEN
                   ec.gg_low_value
               --CAST(REPLACE(ec.gg_low_value, ' ', '') AS NUMERIC(10, 2))
               WHEN ec.si_type = 'Sum Insured Value' THEN
                   CAST(REPLACE(ec.sum_insured, ' ', '') AS NUMERIC(10, 2))
               WHEN ec.si_type = 'Agreed Value' THEN
                   CAST(REPLACE(ec.sum_insured, ' ', '') AS NUMERIC(10, 2))
               ELSE
                   --CAST(REPLACE(ec.sum_insured, ' ', '') AS NUMERIC(10, 2)) 
                   '0.00'
           END AS sum_insured_1,
           --av.excess_type_1,
           --av.excess_amt_1,
           ec.excess AS excess_type_1,
           ec.excess_value AS excess_amt_1,
           ec.excess_value AS deductible,
           ec.ncb AS ncb_level_1,
           ec.downtime,
           ec.downtime_deferment AS downtimedeferment,
           ISNULL(CAST(ec.downtime_indemnity_period AS INT), 0) AS DowntimeIndemnityPeriod,
           ISNULL(CAST(ec.downtime_indemnity_rate AS INT), 0) AS DowntimeIndemnityRate,
           NULL AS driver,
           CASE
               WHEN REPLACE(ec.gg_high_value, ' ', '') = '' THEN
                   0.00
               ELSE
                   CAST(ec.gg_high_value AS NUMERIC(10, 2))
           END AS gg_highvalue,
           CASE
               WHEN REPLACE(ec.gg_kerbweight, ' ', '') = '' THEN
                   0.00
               ELSE
                   CAST(ec.gg_kerbweight AS NUMERIC(10, 2))
           END AS gg_kerbweight,
           CASE
               WHEN REPLACE(ec.gg_low_value, ' ', '') = '' THEN
                   0.00
               ELSE
                   CAST(ec.gg_low_value AS NUMERIC(10, 2))
           END AS gg_lowvalue,
           ec.lattitude,
           ec.longitude,
           ec.main_driver_dob AS MainDriverDob,
           ec.vehicle_class AS veh_class_1,
           ec.radius AS veh_radius_1,
           ec.vin,
           ec.suburb AS veh_suburb_1,
           ec.postcode AS veh_postcode_1,
           ec.state AS veh_state_1,
           ec.registration AS veh_registration,
           ec.vehicle_notes AS veh_notes,
           YEAR(ec.main_driver_dob) AS maindriver_yob_1,
           CASE
               WHEN o.renewal_count = 0 THEN
                   upc.num_vehicles
               ELSE
                   pc.num_vehicles
           END AS vehicle_cnt,
           CASE
               WHEN ec.vehicle_mechanical_q = 'Yes' THEN
                   'Y'
               ELSE
                   'N'
           END AS mechanical_flag_1,
           CASE
               WHEN ec.vehicle_registered_q = 'Yes' THEN
                   'Y'
               ELSE
                   'N'
           END AS registered_flag_1,
           CASE
               WHEN ec.vehicle_rust_q = 'Yes' THEN
                   'Y'
               ELSE
                   'N'
           END AS rust_flag_1,
           CASE
               WHEN ec.hirecar = 'Yes' THEN
                   'Y'
               ELSE
                   'N'
           END AS hirecar_flag_1,
           CASE
               WHEN ec.disability = 'Yes' THEN
                   'Y'
               ELSE
                   'N'
           END AS disability_flag_1,
           e.createdTimestamp AS CreatedTimestamp,
           ISNULL(SUM(perC.premium) OVER (PARTITION BY p.policyDisplayId,o.renewal_count,e.vehicleId,o.latest_endorsement) , 0.00) AS commercial_premium_vehicle,
           ISNULL(SUM(perC.technicalPremium) OVER (PARTITION BY p.policyDisplayId,o.renewal_count,e.vehicleId,o.latest_endorsement), 0.00) AS technical_premium_vehicle,
           cancellation_flag = CASE
                                   WHEN ISNULL(pd.cnt_cancelled, 0) > 0 THEN
                                       'Y'
                                   ELSE
                                       'N'
                               END,
           bankruptcy_flag = CASE
                                 WHEN ISNULL(pd.cnt_bankruptcy, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           insolvency_flag = CASE
                                 WHEN ISNULL(pd.cnt_insolvency, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           criminal_flag = CASE
                               WHEN ISNULL(pd.cnt_criminal, 0) > 0 THEN
                                   'Y'
                               ELSE
                                   'N'
                           END,
           civil_flag = CASE
                            WHEN ISNULL(pd.cnt_civil, 0) > 0 THEN
                                'Y'
                            ELSE
                                'N'
                        END,
           other_flag = CASE
                            WHEN ISNULL(pd.cnt_other, 0) > 0 THEN
                                'Y'
                            ELSE
                                'N'
                        END,
           influence_flag = CASE
                                WHEN ISNULL(pd.cnt_conviction, 0) > 0 THEN
                                    'Y'
                                ELSE
                                    'N'
                            END,
           suspension_flag = CASE
                                 WHEN ISNULL(pd.cnt_driverrestricted, 0) > 0 THEN
                                     'Y'
                                 ELSE
                                     'N'
                             END,
           driving_flag = CASE
                              WHEN ISNULL(pd.cnt_driving, 0) > 0 THEN
                                  'Y'
                              ELSE
                                  'N'
                          END,
           declineinsurance_flag = CASE
                                       WHEN ISNULL(pd.cnt_insurance, 0) > 0 THEN
                                           'Y'
                                       ELSE
                                           'N'
                                   END,
           ISNULL(pd.cnt_civil, 0) AS civil_cnt,
           ISNULL(pd.cnt_cancelled, 0) AS cancellation_cnt,
           ISNULL(pd.cnt_bankruptcy, 0) AS bankruptcy_cnt,
           ISNULL(pd.cnt_insolvency, 0) AS insolvency_cnt,
           ISNULL(pd.cnt_criminal, 0) AS criminal_cnt,
           ISNULL(pd.cnt_other, 0) AS other_cnt,
           '0' AS influence_cnt,
           ISNULL(pd.cnt_driverrestricted, 0) AS suspension_cnt,
           ISNULL(pd.cnt_driving, 0) AS driving_cnt,
           ISNULL(pd.cnt_insurance, 0) AS declineinsurance_cnt,
           CASE
               WHEN ch.policy_id IS NULL THEN
                   'N'
               ELSE
                   'Y'
           END AS fileclaim_flag,
           ISNULL(ch.clm_count_total, 0) AS fileclaim_cnt,
           ISNULL(ch.claim_amt_total, 0.00) AS fileclaim_amt,
           ISNULL(ch.clm_count_12_months, 0) AS fileclaim_cnt_12,
           ISNULL(ch.claim_amt_12_months, 0.00) AS fileclaim_amt_12,
           ISNULL(ch.clm_count_36_months, 0) AS fileclaim_cnt_36,
           ISNULL(ch.claim_amt_36_months, 0.00) AS fileclaim_amt_36,
           ISNULL(ch.clm_count_total_at_fault, 0) AS fileclaim_cnt_nws,
           ISNULL(ch.claim_amt_total_at_fault, 0.00) AS fileclaim_amt_nws,
           ISNULL(ch.clm_count_12_months_at_fault, 0) AS fileclaim_cnt_12_nws,
           ISNULL(ch.claim_amt_12_months_at_fault, 0.00) AS fileclaim_amt_12_nws,
           ISNULL(ch.clm_count_36_months_at_fault, 0) AS fileclaim_cnt_36_nws,
           ISNULL(ch.claim_amt_36_months_at_fault, 0.00) AS fileclaim_amt_36_nws,
           CASE
               WHEN de_claims.policyCharacteristicsLocator IS NULL THEN
                   'N'
               ELSE
                   'Y'
           END AS declineclaim_flag,
           ISNULL(de_claims.declined_claim_cnt, 0) AS declineclaim_cnt,
           ISNULL(de_claims.claim_declined_amount, 0.00) AS declineclaim_amt,
           NULL AS commercial_premium_policy,
           NULL AS technical_premium_policy,
           x.vehicleId,
           x.accessory_type_cnt,
           x.accessory_type_flag_1,
           x.accessory_type_1,
           x.accessory_type_2,
           x.accessory_type_3,
           x.accessory_type_4,
           x.accessory_type_5,
           x.accessory_type_6,
           x.accessory_type_7,
           x.accessory_type_8,
           x.accessory_type_9,
           x.accessory_type_10,
           x.accessory_type_11,
           x.accessory_type_12,
           x.accessory_type_13,
           x.accessory_type_14,
           x.accessory_type_15,
           x.accessory_type_16,
           x.accessory_type_17,
           x.accessory_si_1,
           x.accessory_si_2,
           x.accessory_si_3,
           x.accessory_si_4,
           x.accessory_si_5,
           x.accessory_si_6,
           x.accessory_si_7,
           x.accessory_si_8,
           x.accessory_si_9,
           x.accessory_si_10,
           x.accessory_si_11,
           x.accessory_si_12,
           x.accessory_si_13,
           x.accessory_si_14,
           x.accessory_si_15,
           x.accessory_si_16,
           x.accessory_si_17,
           x.modification_type_cnt,
           x.modification_type_flag_1,
           x.modification_type_1,
           x.modification_type_2,
           x.modification_type_3,
           x.modification_type_4,
           x.modification_type_5,
           x.modification_type_6,
           x.modification_type_7,
           x.modification_type_8,
           x.modification_type_9,
           x.modification_type_10,
           x.modification_type_11,
           x.modification_type_12,
           x.modification_type_13,
           x.modification_type_14,
           x.modification_type_15,
           x.modification_type_16,
           x.modification_type_17,
           x.modification_si_1,
           x.modification_si_2,
           x.modification_si_3,
           x.modification_si_4,
           x.modification_si_5,
           x.modification_si_6,
           x.modification_si_7,
           x.modification_si_8,
           x.modification_si_9,
           x.modification_si_10,
           x.modification_si_11,
           x.modification_si_12,
           x.modification_si_13,
           x.modification_si_14,
           x.modification_si_15,
           x.modification_si_16,
           x.modification_si_17,
           x.attachment_type_cnt,
           x.attachment_type_flag_1,
           x.attachment_type_1,
           x.attachment_type_2,
           x.attachment_type_3,
           x.attachment_type_4,
           x.attachment_type_5,
           x.attachment_type_6,
           x.attachment_type_7,
           x.attachment_type_8,
           x.attachment_type_9,
           x.attachment_type_10,
           x.attachment_type_11,
           x.attachment_type_12,
           x.attachment_type_13,
           x.attachment_type_14,
           x.attachment_type_15,
           x.attachment_type_16,
           x.attachment_type_17,
           x.attachment_si_1,
           x.attachment_si_2,
           x.attachment_si_3,
           x.attachment_si_4,
           x.attachment_si_5,
           x.attachment_si_6,
           x.attachment_si_7,
           x.attachment_si_8,
           x.attachment_si_9,
           x.attachment_si_10,
           x.attachment_si_11,
           x.attachment_si_12,
           x.attachment_si_13,
           x.attachment_si_14,
           x.attachment_si_15,
           x.attachment_si_16,
           x.attachment_si_17,
           x.youngdriver_DOB_cnt,
           x.youngdriver_DOB_flag_1,
           x.youngdriver_DOB_1,
           x.youngdriver_DOB_2,
           x.youngdriver_DOB_3,
           x.youngdriver_DOB_4,
           x.youngdriver_DOB_5,
           x.youngdriver_DOB_6,
           x.youngdriver_DOB_7,
           x.youngdriver_DOB_8,
           x.youngdriver_DOB_9,
           x.youngdriver_DOB_10,
           x.youngdriver_DOB_11,
           x.youngdriver_DOB_12,
           x.youngdriver_DOB_13,
           x.youngdriver_DOB_14,
           x.youngdriver_DOB_15,
           x.youngdriver_DOB_16,
           x.youngdriver_DOB_17,
           x.youngdriver_AgeObtain_1,
           x.youngdriver_AgeObtain_2,
           x.youngdriver_AgeObtain_3,
           x.youngdriver_AgeObtain_4,
           x.youngdriver_AgeObtain_5,
           x.youngdriver_AgeObtain_6,
           x.youngdriver_AgeObtain_7,
           x.youngdriver_AgeObtain_8,
           x.youngdriver_AgeObtain_9,
           x.youngdriver_AgeObtain_10,
           x.youngdriver_AgeObtain_11,
           x.youngdriver_AgeObtain_12,
           x.youngdriver_AgeObtain_13,
           x.youngdriver_AgeObtain_14,
           x.youngdriver_AgeObtain_15,
           x.youngdriver_AgeObtain_16,
           x.youngdriver_AgeObtain_17,
           x.party_type_cnt,
           x.party_type_flag_1,
           x.party_type_1,
           x.party_type_2,
           x.party_type_3,
           x.party_type_4,
           x.party_type_5,
           x.party_type_6,
           x.party_type_7,
           x.party_type_8,
           x.party_type_9,
           x.party_type_10,
           x.party_type_11,
           x.party_type_12,
           x.party_type_13,
           x.party_type_14,
           x.party_type_15,
           x.party_type_16,
           x.party_type_17,
           x.veh_purpose_cnt,
           x.veh_Purpose_1,
           x.veh_Purpose_2,
           x.veh_Purpose_3,
           x.veh_Purpose_4,
           x.veh_Purpose_5,
           x.veh_Purpose_6,
           x.veh_Purpose_7,
           x.veh_Purpose_8,
           x.veh_Purpose_9,
           x.veh_Purpose_10,
           x.veh_Purpose_11,
           x.veh_Purpose_12,
           x.veh_Purpose_13,
           x.veh_Purpose_14,
           x.veh_Purpose_15,
           x.veh_Purpose_16,
           x.veh_Purpose_17,
           x.accessory_si,
           x.modification_si,
           x.attachments_si,
           CASE
               WHEN o.modificationName = 'modification.policy.withdraw' THEN
                   'Withdrawn'
               WHEN o.modificationName = 'modification.policy.cancel' THEN
                   'Cancelled'
               ELSE
                   'Bound'
           END AS policy_status,
           ps.bound_flag,
           ps.quote_flag,
           ps.declined_flag,
           ps.referral_flag,
           o.policyCharacteristicsLocator,
           perC.startTimestamp AS coverage_start_date,
           perC.endTimestamp AS coverage_end_date,
		   ROW_NUMBER() OVER (PARTITION BY p.policyDisplayId,o.renewal_count,e.vehicleId ORDER BY o.latest_endorsement,perc.endTimestamp desc,perc.updatedTimestamp DESC,perc.replacedTimestamp ) AS rn
    FROM AW_SRC.socotra.perilModifications perM
        JOIN AW_SRC.socotra.perilCharacteristics perC
            ON perM.newPerilCharacteristicsLocator = perC.perilCharacteristicsLocator
        JOIN AW_SRC.socotra.exposureCharacteristics ec
            ON perC.exposureCharacteristicsLocator = ec.exposureCharacteristicLocator
        JOIN #original_policy_endorsements o
            ON perC.policyModificationLocator = o.modificationLocator
        JOIN AW_SRC.socotra.policyCharacteristics pc
            ON pc.policyCharacteristicsLocator = perC.policyCharacteristicsLocator
        JOIN AW_SRC.socotra.policies p
            ON p.policyLocator = o.policyLocator
        JOIN AW_SRC.socotra.exposures e
            ON e.exposureLocator = ec.exposureLocator
        JOIN AW_SRC.socotra.perils per
            ON per.perilLocator = perM.perilLocator
        LEFT JOIN claim_history ch
            ON ch.policyCharacteristicsLocator = perC.policyCharacteristicsLocator
        LEFT JOIN policy_decl pd
            ON pd.policyCharacteristicsLocator = perC.policyCharacteristicsLocator
        LEFT JOIN AW_SRC.socotra.occupation oc
            ON oc.OccupationName = pc.occupation
        LEFT JOIN accessories acc
            ON acc.exposureCharacteristicsLocator = perC.exposureCharacteristicsLocator
        LEFT JOIN attachments att
            ON att.exposureCharacteristicsLocator = perC.exposureCharacteristicsLocator
        LEFT JOIN vehicle_modificiations v_mods
            ON v_mods.exposureCharacteristicsLocator = perC.exposureCharacteristicsLocator
        LEFT JOIN parties party
            ON party.exposureCharacteristicsLocator = perC.exposureCharacteristicsLocator
        LEFT JOIN driving dr
            ON perC.policyLocator = dr.policyLocator
        LEFT JOIN declined_claims de_claims
            ON de_claims.policyCharacteristicsLocator = perC.policyCharacteristicsLocator
        LEFT JOIN x
            ON x.vehicleId = e.vehicleId
        LEFT JOIN AW_SRC.socotra.v_policy_status ps
            ON ps.policy_id = p.policyDisplayId
        LEFT JOIN unique_pc upc
            ON upc.policyLocator = o.policyLocator
    WHERE 1 = 1
          --AND perM.replacedPerilCharacteristicsLocator IS NULL
		  AND   perC.endTimestamp > CASE WHEN o.renewal_count >0 THEN o.renewal_effective_date ELSE o.policy_quote_date END
		  ) AS aaa WHERE rn = 1;

/*************END VEHICLE****************************/

/*************START DUPLICATE CHECKS****************************/

        
		SELECT policy_id_ren_cnt,
			   policy_id,
			   COUNT(*) AS cnt
		INTO   #dupes
		  FROM #policies
		 GROUP BY policy_id_ren_cnt,
				  policy_id
		HAVING COUNT(*) > 1;

		SELECT policy_id_ren_cnt,
			   policy_id,
			   vehicle_id,
			   COUNT(*) AS cnt
		INTO   #v_dupes
		  FROM #vehicles
		 GROUP BY policy_id_ren_cnt,
				  policy_id,
				  vehicle_id
		HAVING COUNT(*) > 1;

		DELETE #policies
		 WHERE policy_id IN ( SELECT DISTINCT policy_id FROM #dupes );
		DELETE #vehicles
		 WHERE policy_id IN ( SELECT DISTINCT policy_id FROM #dupes );

		DELETE #policies
		 WHERE policy_id IN ( SELECT DISTINCT policy_id FROM #v_dupes );
		DELETE #vehicles
		 WHERE policy_id IN ( SELECT DISTINCT policy_id FROM #v_dupes );

/*************END DUPLICATE CHECKS****************************/
  
    BEGIN TRANSACTION;

				INSERT INTO Sandbox.nreilly.socotra_dupes
				SELECT *,
					   GETDATE()
				  FROM #dupes;
				PRINT 'insert policies';


		INSERT INTO Sandbox.nreilly.socotra_dupes
		SELECT policy_id_ren_cnt,
			   policy_id,
			   cnt,
			   GETDATE()
		  FROM #v_dupes;

            DELETE ss_replication.dbo.AUCA_policy
            WHERE policy_id IN
                  (
                      SELECT policy_id FROM #policies
                  );

            INSERT INTO ss_replication.dbo.AUCA_policy
            (
                policy_id,
                quote_date_csv,
                eff_start_date_csv,
                eff_end_date_csv,
                Product,
                insured_name,
                insured_address1,
                insured_address2,
                policy_suburb,
                policy_state,
                policy_postalcode,
                gnaf_id,
                occupation,
                occupationcode,
                broker_id,
                broker_firstname,
                broker_lastname,
                is_holdingbroker,
                broker_email,
                broker_fax,
                broker_mobile,
                broker_phone,
                holding_uw,
                installment_flag,
                itc_percent,
                stampduty_flag,
                fees,
                gross_fees,
                policyfees_currency,
                vehicle_cnt,
                policy_status,
                cancellation_flag,
                bankruptcy_flag,
                insolvency_flag,
                criminal_flag,
                civil_flag,
                other_flag,
                influence_flag,
                suspension_flag,
                driving_flag,
                declineinsurance_flag,
                civil_cnt,
                cancellation_cnt,
                bankruptcy_cnt,
                insolvency_cnt,
                criminal_cnt,
                other_cnt,
                influence_cnt,
                suspension_cnt,
                driving_cnt,
                declineinsurance_cnt,
                commercial_premium_policy,
                technical_premium_policy,
                premium_currency,
                fileclaim_flag,
                fileclaim_cnt,
                fileclaim_amt,
                fileclaim_cnt_12,
                fileclaim_amt_12,
                fileclaim_cnt_36,
                fileclaim_amt_36,
                fileclaim_cnt_nws,
                fileclaim_amt_nws,
                fileclaim_cnt_12_nws,
                fileclaim_amt_12_nws,
                fileclaim_cnt_36_nws,
                fileclaim_amt_36_nws,
                declineclaim_flag,
                declineclaim_cnt,
                declineclaim_amt,
                veh_purpose_cnt,
                accessory_type_cnt,
                modification_type_cnt,
                attachment_type_cnt,
                youngdriver_dob_cnt,
                party_type_cnt,
                bound_flag,
                quote_flag,
                declined_flag,
                referral_flag,
                prem_adjustment,
                comm_adjustment,
                renewal_count,
                policy_id_ren_cnt
            )
            SELECT policy_id,
                   quote_date_csv,
                   eff_start_date_csv,
                   eff_end_date_csv,
                   product,
                   insured_name,
                   insured_address1,
                   insured_address2,
                   policy_suburb,
                   policy_state,
                   policy_postalcode,
                   gnaf_id,
                   occupation,
                   OccupationCode,
                   broker_id,
                   broker_firstname,
                   broker_lastname,
                   is_holdingbroker,
                   broker_email,
                   broker_fax,
                   broker_mobile,
                   broker_phone,
                   holding_uw,
                   installment_flag,
                   itc_percent,
                   stampduty_flag,
                   fees,
                   gross_fees,
                   policyfees_currency,
                   vehicle_cnt,
                   policy_status,
                   cancellation_flag,
                   bankruptcy_flag,
                   insolvency_flag,
                   criminal_flag,
                   civil_flag,
                   other_flag,
                   influence_flag,
                   suspension_flag,
                   driving_flag,
                   declineinsurance_flag,
                   civil_cnt,
                   cancellation_cnt,
                   bankruptcy_cnt,
                   insolvency_cnt,
                   criminal_cnt,
                   other_cnt,
                   influence_cnt,
                   suspension_cnt,
                   driving_cnt,
                   declineinsurance_cnt,
                   commercial_premium_policy,
                   technical_premium_policy,
                   premium_currency,
                   fileclaim_flag,
                   fileclaim_cnt,
                   fileclaim_amt,
                   fileclaim_cnt_12,
                   fileclaim_amt_12,
                   fileclaim_cnt_36,
                   fileclaim_amt_36,
                   fileclaim_cnt_nws,
                   fileclaim_amt_nws,
                   fileclaim_cnt_12_nws,
                   fileclaim_amt_12_nws,
                   fileclaim_cnt_36_nws,
                   fileclaim_amt_36_nws,
                   declineclaim_flag,
                   declineclaim_cnt,
                   declineclaim_amt,
                   veh_purpose_cnt,
                   accessory_type_cnt,
                   modification_type_cnt,
                   attachment_type_cnt,
                   youngdriver_dob_cnt,
                   party_type_cnt,
                   bound_flag,
                   quote_flag,
                   declined_flag,
                   referral_flag,
                   prem_adjustment,
                   comm_adjustment,
                   renewal_count,
                   policy_id_ren_cnt
            FROM #policies;

            PRINT 'insert vehicles';

            DELETE ss_replication.dbo.AUCA_vehicle
            WHERE policy_id IN
                  (
                      SELECT policy_id FROM #vehicles AS V
                  );

            INSERT INTO ss_replication..AUCA_vehicle
            (
               policy_id,
                   vehicle_id,
                   exposurename,
                   veh_year,
                   veh_make,
                   veh_model,
                   veh_variant,
                   veh_desc,
                   nvic2,
                   veh_usage_1,
                   veh_address_1,
                   veh_address_2,
                   cover_type_1,
                   si_type_1,
                   sum_insured_1,
                   excess_type_1,
                   excess_amt_1,
                   ncb_level_1,
                   downtime,
                   downtimedeferment,
                   DowntimeIndemnityPeriod,
                   DowntimeIndemnityRate,
                   driver,
                   gg_highvalue,
                   gg_kerbweight,
                   gg_lowvalue,
                   lattitude,
                   longitude,
                   MainDriverDob,
                   veh_class_1,
                   veh_radius_1,
                   vin,
                   veh_suburb_1,
                   veh_postcode_1,
                   veh_state_1,
                   veh_registration,
                   veh_notes,
                   maindriver_yob_1,
                   vehicle_cnt,
                   mechanical_flag_1,
                   registered_flag_1,
                   rust_flag_1,
                   hirecar_flag_1,
                   disability_flag_1,
                   CreatedTimestamp,
                   commercial_premium_vehicle,
                   technical_premium_vehicle,
                   deductible,
                   cancellation_flag,
                   bankruptcy_flag,
                   insolvency_flag,
                   criminal_flag,
                   civil_flag,
                   other_flag,
                   influence_flag,
                   suspension_flag,
                   driving_flag,
                   declineinsurance_flag,
                   cancellation_cnt,
                   bankruptcy_cnt,
                   insolvency_cnt,
                   criminal_cnt,
                   civil_cnt,
                   other_cnt,
                   influence_cnt,
                   suspension_cnt,
                   driving_cnt,
                   declineinsurance_cnt,
                   fileclaim_flag,
                   fileclaim_cnt,
                   fileclaim_amt,
                   fileclaim_cnt_12,
                   fileclaim_amt_12,
                   fileclaim_cnt_36,
                   fileclaim_amt_36,
                   fileclaim_cnt_nws,
                   fileclaim_amt_nws,
                   fileclaim_cnt_12_nws,
                   fileclaim_amt_12_nws,
                   fileclaim_cnt_36_nws,
                   fileclaim_amt_36_nws,
                   declineclaim_flag,
                   declineclaim_cnt,
                   declineclaim_amt,
                   commercial_premium_policy,
                   technical_premium_policy,
                   accessory_type_cnt,
                   accessory_type_flag_1,
                   accessory_type_1,
                   accessory_type_2,
                   accessory_type_3,
                   accessory_type_4,
                   accessory_type_5,
                   accessory_type_6,
                   accessory_type_7,
                   accessory_type_8,
                   accessory_type_9,
                   accessory_type_10,
                   accessory_type_11,
                   accessory_type_12,
                   accessory_type_13,
                   accessory_type_14,
                   accessory_type_15,
                   accessory_type_16,
                   accessory_type_17,
                   accessory_si_1,
                   accessory_si_2,
                   accessory_si_3,
                   accessory_si_4,
                   accessory_si_5,
                   accessory_si_6,
                   accessory_si_7,
                   accessory_si_8,
                   accessory_si_9,
                   accessory_si_10,
                   accessory_si_11,
                   accessory_si_12,
                   accessory_si_13,
                   accessory_si_14,
                   accessory_si_15,
                   accessory_si_16,
                   accessory_si_17,
                   modification_type_cnt,
                   modification_type_flag_1,
                   modification_type_1,
                   modification_type_2,
                   modification_type_3,
                   modification_type_4,
                   modification_type_5,
                   modification_type_6,
                   modification_type_7,
                   modification_type_8,
                   modification_type_9,
                   modification_type_10,
                   modification_type_11,
                   modification_type_12,
                   modification_type_13,
                   modification_type_14,
                   modification_type_15,
                   modification_type_16,
                   modification_type_17,
                   modification_si_1,
                   modification_si_2,
                   modification_si_3,
                   modification_si_4,
                   modification_si_5,
                   modification_si_6,
                   modification_si_7,
                   modification_si_8,
                   modification_si_9,
                   modification_si_10,
                   modification_si_11,
                   modification_si_12,
                   modification_si_13,
                   modification_si_14,
                   modification_si_15,
                   modification_si_16,
                   modification_si_17,
                   attachment_type_cnt,
                   attachment_type_flag_1,
                   attachment_type_1,
                   attachment_type_2,
                   attachment_type_3,
                   attachment_type_4,
                   attachment_type_5,
                   attachment_type_6,
                   attachment_type_7,
                   attachment_type_8,
                   attachment_type_9,
                   attachment_type_10,
                   attachment_type_11,
                   attachment_type_12,
                   attachment_type_13,
                   attachment_type_14,
                   attachment_type_15,
                   attachment_type_16,
                   attachment_type_17,
                   attachment_si_1,
                   attachment_si_2,
                   attachment_si_3,
                   attachment_si_4,
                   attachment_si_5,
                   attachment_si_6,
                   attachment_si_7,
                   attachment_si_8,
                   attachment_si_9,
                   attachment_si_10,
                   attachment_si_11,
                   attachment_si_12,
                   attachment_si_13,
                   attachment_si_14,
                   attachment_si_15,
                   attachment_si_16,
                   attachment_si_17,
                   youngdriver_DOB_cnt,
                   youngdriver_DOB_flag_1,
                   youngdriver_DOB_1,
                   youngdriver_DOB_2,
                   youngdriver_DOB_3,
                   youngdriver_DOB_4,
                   youngdriver_DOB_5,
                   youngdriver_DOB_6,
                   youngdriver_DOB_7,
                   youngdriver_DOB_8,
                   youngdriver_DOB_9,
                   youngdriver_DOB_10,
                   youngdriver_DOB_11,
                   youngdriver_DOB_12,
                   youngdriver_DOB_13,
                   youngdriver_DOB_14,
                   youngdriver_DOB_15,
                   youngdriver_DOB_16,
                   youngdriver_DOB_17,
                   youngdriver_AgeObtain_1,
                   youngdriver_AgeObtain_2,
                   youngdriver_AgeObtain_3,
                   youngdriver_AgeObtain_4,
                   youngdriver_AgeObtain_5,
                   youngdriver_AgeObtain_6,
                   youngdriver_AgeObtain_7,
                   youngdriver_AgeObtain_8,
                   youngdriver_AgeObtain_9,
                   youngdriver_AgeObtain_10,
                   youngdriver_AgeObtain_11,
                   youngdriver_AgeObtain_12,
                   youngdriver_AgeObtain_13,
                   youngdriver_AgeObtain_14,
                   youngdriver_AgeObtain_15,
                   youngdriver_AgeObtain_16,
                   youngdriver_AgeObtain_17,
                   party_type_cnt,
                   party_type_flag_1,
                   party_type_1,
                   party_type_2,
                   party_type_3,
                   party_type_4,
                   party_type_5,
                   party_type_6,
                   party_type_7,
                   party_type_8,
                   party_type_9,
                   party_type_10,
                   party_type_11,
                   party_type_12,
                   party_type_13,
                   party_type_14,
                   party_type_15,
                   party_type_16,
                   party_type_17,
                   veh_purpose_cnt,
                   veh_Purpose_1,
                   veh_Purpose_2,
                   veh_Purpose_3,
                   veh_Purpose_4,
                   veh_Purpose_5,
                   veh_Purpose_6,
                   veh_Purpose_7,
                   veh_Purpose_8,
                   veh_Purpose_9,
                   veh_Purpose_10,
                   veh_Purpose_11,
                   veh_Purpose_12,
                   veh_Purpose_13,
                   veh_Purpose_14,
                   veh_Purpose_15,
                   veh_Purpose_16,
                   veh_Purpose_17,
                   bound_flag,
                   quote_flag,
                   declined_flag,
                   referral_flag,
                   accessory_si,
                   modification_si,
                   attachments_si,
                   renewal_count,
                   policy_id_ren_cnt,
                   coverage_start_date,
                   coverage_end_date
            )
            SELECT policy_id,
                   vehicle_id,
                   exposurename,
                   veh_year,
                   veh_make,
                   veh_model,
                   veh_variant,
                   veh_desc,
                   nvic2,
                   veh_usage_1,
                   veh_address_1,
                   veh_address_2,
                   cover_type_1,
                   si_type_1,
                   sum_insured_1,
                   excess_type_1,
                   excess_amt_1,
                   ncb_level_1,
                   downtime,
                   downtimedeferment,
                   DowntimeIndemnityPeriod,
                   DowntimeIndemnityRate,
                   driver,
                   gg_highvalue,
                   gg_kerbweight,
                   gg_lowvalue,
                   lattitude,
                   longitude,
                   MainDriverDob,
                   veh_class_1,
                   veh_radius_1,
                   vin,
                   veh_suburb_1,
                   veh_postcode_1,
                   veh_state_1,
                   veh_registration,
                   veh_notes,
                   maindriver_yob_1,
                   vehicle_cnt,
                   mechanical_flag_1,
                   registered_flag_1,
                   rust_flag_1,
                   hirecar_flag_1,
                   disability_flag_1,
                   CreatedTimestamp,
                   commercial_premium_vehicle,
                   technical_premium_vehicle,
                   deductible,
                   cancellation_flag,
                   bankruptcy_flag,
                   insolvency_flag,
                   criminal_flag,
                   civil_flag,
                   other_flag,
                   influence_flag,
                   suspension_flag,
                   driving_flag,
                   declineinsurance_flag,
                   cancellation_cnt,
                   bankruptcy_cnt,
                   insolvency_cnt,
                   criminal_cnt,
                   civil_cnt,
                   other_cnt,
                   influence_cnt,
                   suspension_cnt,
                   driving_cnt,
                   declineinsurance_cnt,
                   fileclaim_flag,
                   fileclaim_cnt,
                   fileclaim_amt,
                   fileclaim_cnt_12,
                   fileclaim_amt_12,
                   fileclaim_cnt_36,
                   fileclaim_amt_36,
                   fileclaim_cnt_nws,
                   fileclaim_amt_nws,
                   fileclaim_cnt_12_nws,
                   fileclaim_amt_12_nws,
                   fileclaim_cnt_36_nws,
                   fileclaim_amt_36_nws,
                   declineclaim_flag,
                   declineclaim_cnt,
                   declineclaim_amt,
                   commercial_premium_policy,
                   technical_premium_policy,
                   accessory_type_cnt,
                   accessory_type_flag_1,
                   accessory_type_1,
                   accessory_type_2,
                   accessory_type_3,
                   accessory_type_4,
                   accessory_type_5,
                   accessory_type_6,
                   accessory_type_7,
                   accessory_type_8,
                   accessory_type_9,
                   accessory_type_10,
                   accessory_type_11,
                   accessory_type_12,
                   accessory_type_13,
                   accessory_type_14,
                   accessory_type_15,
                   accessory_type_16,
                   accessory_type_17,
                   accessory_si_1,
                   accessory_si_2,
                   accessory_si_3,
                   accessory_si_4,
                   accessory_si_5,
                   accessory_si_6,
                   accessory_si_7,
                   accessory_si_8,
                   accessory_si_9,
                   accessory_si_10,
                   accessory_si_11,
                   accessory_si_12,
                   accessory_si_13,
                   accessory_si_14,
                   accessory_si_15,
                   accessory_si_16,
                   accessory_si_17,
                   modification_type_cnt,
                   modification_type_flag_1,
                   modification_type_1,
                   modification_type_2,
                   modification_type_3,
                   modification_type_4,
                   modification_type_5,
                   modification_type_6,
                   modification_type_7,
                   modification_type_8,
                   modification_type_9,
                   modification_type_10,
                   modification_type_11,
                   modification_type_12,
                   modification_type_13,
                   modification_type_14,
                   modification_type_15,
                   modification_type_16,
                   modification_type_17,
                   modification_si_1,
                   modification_si_2,
                   modification_si_3,
                   modification_si_4,
                   modification_si_5,
                   modification_si_6,
                   modification_si_7,
                   modification_si_8,
                   modification_si_9,
                   modification_si_10,
                   modification_si_11,
                   modification_si_12,
                   modification_si_13,
                   modification_si_14,
                   modification_si_15,
                   modification_si_16,
                   modification_si_17,
                   attachment_type_cnt,
                   attachment_type_flag_1,
                   attachment_type_1,
                   attachment_type_2,
                   attachment_type_3,
                   attachment_type_4,
                   attachment_type_5,
                   attachment_type_6,
                   attachment_type_7,
                   attachment_type_8,
                   attachment_type_9,
                   attachment_type_10,
                   attachment_type_11,
                   attachment_type_12,
                   attachment_type_13,
                   attachment_type_14,
                   attachment_type_15,
                   attachment_type_16,
                   attachment_type_17,
                   attachment_si_1,
                   attachment_si_2,
                   attachment_si_3,
                   attachment_si_4,
                   attachment_si_5,
                   attachment_si_6,
                   attachment_si_7,
                   attachment_si_8,
                   attachment_si_9,
                   attachment_si_10,
                   attachment_si_11,
                   attachment_si_12,
                   attachment_si_13,
                   attachment_si_14,
                   attachment_si_15,
                   attachment_si_16,
                   attachment_si_17,
                   youngdriver_DOB_cnt,
                   youngdriver_DOB_flag_1,
                   youngdriver_DOB_1,
                   youngdriver_DOB_2,
                   youngdriver_DOB_3,
                   youngdriver_DOB_4,
                   youngdriver_DOB_5,
                   youngdriver_DOB_6,
                   youngdriver_DOB_7,
                   youngdriver_DOB_8,
                   youngdriver_DOB_9,
                   youngdriver_DOB_10,
                   youngdriver_DOB_11,
                   youngdriver_DOB_12,
                   youngdriver_DOB_13,
                   youngdriver_DOB_14,
                   youngdriver_DOB_15,
                   youngdriver_DOB_16,
                   youngdriver_DOB_17,
                   youngdriver_AgeObtain_1,
                   youngdriver_AgeObtain_2,
                   youngdriver_AgeObtain_3,
                   youngdriver_AgeObtain_4,
                   youngdriver_AgeObtain_5,
                   youngdriver_AgeObtain_6,
                   youngdriver_AgeObtain_7,
                   youngdriver_AgeObtain_8,
                   youngdriver_AgeObtain_9,
                   youngdriver_AgeObtain_10,
                   youngdriver_AgeObtain_11,
                   youngdriver_AgeObtain_12,
                   youngdriver_AgeObtain_13,
                   youngdriver_AgeObtain_14,
                   youngdriver_AgeObtain_15,
                   youngdriver_AgeObtain_16,
                   youngdriver_AgeObtain_17,
                   party_type_cnt,
                   party_type_flag_1,
                   party_type_1,
                   party_type_2,
                   party_type_3,
                   party_type_4,
                   party_type_5,
                   party_type_6,
                   party_type_7,
                   party_type_8,
                   party_type_9,
                   party_type_10,
                   party_type_11,
                   party_type_12,
                   party_type_13,
                   party_type_14,
                   party_type_15,
                   party_type_16,
                   party_type_17,
                   veh_purpose_cnt,
                   veh_Purpose_1,
                   veh_Purpose_2,
                   veh_Purpose_3,
                   veh_Purpose_4,
                   veh_Purpose_5,
                   veh_Purpose_6,
                   veh_Purpose_7,
                   veh_Purpose_8,
                   veh_Purpose_9,
                   veh_Purpose_10,
                   veh_Purpose_11,
                   veh_Purpose_12,
                   veh_Purpose_13,
                   veh_Purpose_14,
                   veh_Purpose_15,
                   veh_Purpose_16,
                   veh_Purpose_17,
                   bound_flag,
                   quote_flag,
                   declined_flag,
                   referral_flag,
                   accessory_si,
                   modification_si,
                   attachments_si,
                   renewal_count,
                   policy_id_ren_cnt,
                   coverage_start_date,
                   coverage_end_date
            FROM #vehicles;



            UPDATE ap
            SET ap.veh_purpose_cnt = av.veh_purpose_cnt
            FROM ss_replication..AUCA_policy ap
                JOIN
                (
                    SELECT policy_id_ren_cnt,
                           SUM(veh_purpose_cnt) AS veh_purpose_cnt
                    FROM ss_replication..AUCA_vehicle
                    GROUP BY policy_id_ren_cnt
                ) AS av
                    ON av.policy_id_ren_cnt = ap.policy_id_ren_cnt
			WHERE EXISTS
                  (
                      SELECT 1  FROM #policies p WHERE p.policy_id = ap.policy_id
                  );


			
            UPDATE ap
            SET ap.opportunityId = av.opportunity_id
            FROM ss_replication..AUCA_policy ap
                JOIN
                (
				SELECT pol.policyDisplayId,MAX(PC.opportunity_id) AS opportunity_id
                FROM AW_SRC.socotra.policies pol
                LEFT JOIN AW_SRC.socotra.policyCharacteristics AS PC
                   ON pol.policyLocator = pc.policyLocator
                 WHERE ISNULL(pc.opportunity_id,'') != ''
				  GROUP BY pol.policyDisplayId
                ) AS av
                    ON av.policyDisplayId= ap.policy_id
			WHERE EXISTS
                  (
                      SELECT 1  FROM #policies p WHERE p.policy_id = ap.policy_id
                  );

			 UPDATE ap
            SET ap.opportunityId = av.opportunity_id
            FROM ss_replication..AUCA_vehicle AS  ap
                JOIN
                (
				SELECT pol.policyDisplayId,MAX(PC.opportunity_id) AS opportunity_id
                FROM AW_SRC.socotra.policies pol
                LEFT JOIN AW_SRC.socotra.policyCharacteristics AS PC
                   ON pol.policyLocator = pc.policyLocator
                 WHERE ISNULL(pc.opportunity_id,'') != ''
				 GROUP BY pol.policyDisplayId
                ) AS av
                    ON av.policyDisplayId= ap.policy_id
			WHERE EXISTS
                  (
                      SELECT 1  FROM #policies p WHERE p.policy_id = ap.policy_id
                  );


/***************mark the processed records*********************/
UPDATE AW_SRC.socotra.eventStream
   SET sent_to_pricing = 1
 WHERE locatorValue IN (   SELECT DISTINCT policyLocator
                             FROM #policies p
                             JOIN AW_SRC.socotra.policies p2
                               ON p.policy_id = p2.policyDisplayId );


 
        SELECT  @v_rows_processed = ROWCOUNT_BIG();

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;									
							

            COMMIT TRANSACTION; 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading AUCA_policy and AUCA_Vehicle '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
