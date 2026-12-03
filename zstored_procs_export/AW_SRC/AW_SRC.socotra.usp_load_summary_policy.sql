-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_summary_policy


CREATE PROCEDURE socotra.usp_load_summary_policy

AS 
    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	
	BEGIN TRANSACTION

	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#policies_to_load'))
	DROP TABLE #policies_to_load; 

	CREATE TABLE #policies_to_load 
	(policy_id VARCHAR(50) NOT NULL,
	 policy_locator VARCHAR(50) NOT NULL
	);

	CREATE INDEX IX_policy ON #policies_to_load(policy_locator);

	--stage the unique policies
	INSERT INTO #policies_to_load
	SELECT 	DISTINCT 
			p.policyDisplayId AS policy_id,
			p.policyLocator
	FROM	AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK)
			INNER JOIN AW_SRC.socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
			INNER JOIN AW_SRC.socotra.eventStream es WITH(NOLOCK) ON es.locatorValue = pc.policyLocator AND locatorType = 'policyLocator' AND ISNULL(sent_to_pricing,0) = 0
	WHERE	
			ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST';


--clean and reload latest policy changes
TRUNCATE TABLE AW_SRC.socotra.summary_policy;


INSERT INTO AW_SRC.socotra.summary_policy 
(	   policy_id,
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
	   premium_currency,
	   prem_adjustment,
	   comm_adjustment)
SELECT a.policy_id,
       a.quote_date_csv,
       a.eff_start_date_csv,
       a.eff_end_date_csv,
       a.Product,
       a.insured_name,
       a.insured_address1,
       a.insured_address2,
       a.policy_suburb,
       a.policy_state,
       a.policy_postalcode,
       a.gnaf_id,
       a.occupation,
       a.occupationcode,
       a.broker_id,
       a.broker_firstname,
       a.broker_lastname,
       a.is_holdingbroker,
       a.broker_email,
       a.broker_fax,
       a.broker_mobile,
       a.broker_phone,
       a.holding_uw,
       a.installment_flag,
       a.itc_percent,
       a.stampduty_flag,
       a.fees,
       a.gross_fees,
       a.policyfees_currency,
       a.vehicle_cnt,
       a.policy_status,
	   a.premium_currency,
	   a.prem_adjustment,
	   a.comm_adjustment
FROM	(
SELECT	DISTINCT
		p.policydisplayid AS policy_id,
		p.createdtimestamp AS quote_date_csv,
		p.originalContractStartTimestamp AS eff_start_date_csv, 
		p.effectiveContractEndTimestamp AS eff_end_date_csv ,
		p.productName AS Product, --is missing

		UPPER(pc.insured) AS insured_name,
		--UPPER('') AS insured_lastname,
		pc.address1 AS insured_address1,
		pc.address2 AS insured_address2,
        pc.suburb AS policy_suburb,
		UPPER(pc.state) AS policy_state,
		UPPER(pc.postcode) AS policy_postalcode,
		pc.gnaf_id AS gnaf_id,
		pc.occupation AS occupation,
        o.OccupationCode AS occupationcode,

		pc.broker_id AS broker_id,
		UPPER(pc.broker_firstname) AS broker_firstname,
        UPPER(pc.Broker_Lastname) AS broker_lastname,
		pc.holding_broker_q AS is_holdingbroker,
		pc.broker_email AS broker_email,
        pc.broker_fax AS broker_fax, 
        pc.broker_mobile AS broker_mobile,
        pc.broker_phone AS broker_phone,
		UPPER(pc.holding_uw) AS holding_uw ,
		CASE WHEN pc.installments = 'Yes' THEN 'Y' ELSE 'N' END AS installment_flag ,
		pc.itc_percentage AS itc_percent,
		pc.stamp_exemption AS stampduty_flag,
		CAST(0 AS MONEY) AS fees, --is missing
		CAST(0 AS MONEY) AS gross_fees, -- is missing
		NULL AS policyfees_currency,
		CAST(pc.num_vehicles AS INT) AS vehicle_cnt,
        NULL AS policy_status , -- is missing    
		RANK() OVER (PARTITION BY p.policyLocator ORDER BY pc.endTimestamp DESC) AS is_current ,
		pc.grossPremiumCurrency AS premium_currency ,
		NULLIF(pc.prem_adjustment,'') AS prem_adjustment ,
		NULLIF(pc.comm_adjustment, '') AS comm_adjustment
FROM	
		AW_SRC.socotra.policies p
		INNER JOIN #policies_to_load pl ON p.policyLocator = pl.policy_locator
		LEFT JOIN AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyLocator = pl.policy_locator
		LEFT JOIN AW_SRC.socotra.Occupation o WITH(NOLOCK) ON o.OccupationName = pc.occupation
WHERE
		pc.replacedTimestamp = '1900-01-01 00:00:00.000'
		) a
WHERE	a.is_current = 1 ;


---------------------------------------------------------------------------------------------------------------------------------------------------------------
--UPDATE premium, claim & vehicle metrics/flags

;WITH	premiums	
		AS	(
		SELECT	pl.policy_id,SUM(premiumChange) AS commercial_premium
		FROM	AW_SRC.socotra.modifications m
				INNER JOIN #policies_to_load pl ON pl.policy_locator = m.policyLocator
		GROUP BY pl.policy_id
			),
		technical_premium 
		AS (
		SELECT	pl.policy_id,
				SUM(plc.technicalPremium) AS technical_premium,
				COUNT(DISTINCT ec.exposureLocator) AS vehicle_cnt
		FROM	AW_SRC.socotra.policies p
				INNER JOIN #policies_to_load pl ON pl.policy_locator = p.policyLocator
				INNER JOIN AW_SRC.socotra.perilCharacteristics plc ON plc.policyLocator = p.policyLocator
				INNER JOIN AW_SRC.socotra.exposureCharacteristics ec ON ec.policyLocator = plc.policyLocator AND ec.exposureCharacteristicLocator = plc.exposureCharacteristicsLocator
		WHERE	plc.replacedTimestamp = '1900-01-01 00:00:00.000'
				AND ec.replacedTimestamp = '1900-01-01 00:00:00.000'
		GROUP BY pl.policy_id
			),

		vehicle_metrics
		AS (
					SELECT	pl.policy_id AS policy_id,
							SUM(veh_pur.purpose_cnt) AS veh_purpose_cnt,
							SUM(veh_acc.accessory_type_cnt) AS accessory_type_cnt,
							SUM(veh_mod.modification_type_cnt) AS modification_type_cnt,
							SUM(veh_att.attachment_type_cnt) AS attachment_type_cnt,
							SUM(veh_you.youngdriver_cnt) AS youngdriver_yob_cnt,
							SUM(veh_par.party_type_cnt) AS party_type_cnt
					FROM	#policies_to_load pl
							INNER JOIN AW_SRC.socotra.exposures e ON e.policyLocator = pl.policy_locator
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_purpose veh_pur ON e.vehicleId = veh_pur.vehicle_id
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_accessories veh_acc ON e.vehicleid = veh_acc.vehicle_id
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_modifications veh_mod ON e.vehicleid = veh_mod.vehicle_id
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_attachments veh_att ON e.vehicleid = veh_att.vehicle_id
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_youngdriver veh_you ON e.vehicleid = veh_you.vehicle_id
							LEFT JOIN AW_SRC.socotra.v_summary_vehicle_party veh_par ON e.vehicleid = veh_par.vehicle_id
					GROUP BY pl.policy_id
			),

		claim_decline
		AS (
				SELECT 
						c.policy_id AS policyid ,
						'Y' AS declineclaim_flag ,
						COUNT(c.groupLocator) AS declineclaim_cnt ,
						SUM(CAST(c.claim_declined_amount AS MONEY)) AS declineclaim_amt
				FROM	
						(
						SELECT 
								pl.policy_id ,
								c.claim_declined_amount,
								c.grouplocator,
								RANK() OVER(PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
						FROM	AW_SRC.socotra.claims_declined_group c WITH(NOLOCK)
								INNER JOIN AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyCharacteristicsLocator = c.policyCharacteristicsLocator
								INNER JOIN #policies_to_load pl ON pl.policy_locator = pc.policyLocator
						WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
						) AS c
				WHERE	c.is_current = 1
				GROUP BY
						c.policy_id
			)

UPDATE	sv 
SET		sv.declineclaim_amt = ISNULL(cd.declineclaim_amt,0) ,
		sv.declineclaim_cnt = ISNULL(cd.declineclaim_cnt,0) ,
		sv.declineclaim_flag = CASE WHEN cd.policyid IS NOT NULL THEN 'Y' ELSE 'N' END ,

		sv.commercial_premium_policy = ISNULL(pr.commercial_premium,0) ,
		sv.technical_premium_policy = ISNULL(tp.technical_premium,0) ,
		sv.vehicle_cnt = ISNULL(tp.vehicle_cnt,0) ,
		sv.policy_status = ps.policy_status ,
		sv.bound_flag = ps.bound_flag ,
		sv.quote_flag = ps.quote_flag ,
		sv.declined_flag = ps.declined_flag ,
		sv.referral_flag = ps.referral_flag ,

		sv.veh_purpose_cnt = ISNULL(v.veh_purpose_cnt,0) ,
		sv.accessory_type_cnt = ISNULL(v.accessory_type_cnt,0),
		sv.attachment_type_cnt = ISNULL(v.attachment_type_cnt,0),
		sv.modification_type_cnt = ISNULL(v.modification_type_cnt,0),
		sv.youngdriver_dob_cnt = ISNULL(v.youngdriver_yob_cnt,0),
		sv.party_type_cnt = ISNULL(v.party_type_cnt,0)

FROM	AW_SRC.socotra.summary_policy sv
		LEFT JOIN claim_decline cd ON cd.policyid = sv.policy_id 
		LEFT JOIN premiums pr ON pr.policy_id = sv.policy_id
		LEFT JOIN technical_premium tp ON tp.policy_id = sv.policy_id
		LEFT JOIN AW_SRC.socotra.v_policy_status ps ON ps.policy_id = sv.policy_id
		LEFT JOIN vehicle_metrics v ON v.policy_id = sv.policy_id ;

---------------------------------------------------------------------------------------------------------------------------------------------------------------

;WITH	policy_decl
AS 
(
SELECT
		 pivot_decl.policy_id
		,pivot_decl.civil AS cnt_civil
		,pivot_decl.cancelled AS cnt_cancelled
		,pivot_decl.bankrupt AS cnt_bankruptcy
		,pivot_decl.insolvent AS cnt_insolvency
		,pivot_decl.criminal AS cnt_criminal
		,pivot_decl.other AS cnt_other
		,pivot_decl.conviction AS cnt_conviction
		,pivot_decl.driverrestricted AS cnt_driverrestricted
		,pivot_decl.driving AS cnt_driving
		,pivot_decl.insurance AS cnt_insurance
FROM 
(
SELECT	 decl_m.policy_id AS policy_id
		,decl_m.decl_type
		,COUNT(decl_m.Id) AS decl_cnt
FROM	
(SELECT	p.policy_id AS policy_id,
		decl.decl_type,
		decl.Id,
		RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
FROM	
		AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK)
		LEFT JOIN (	SELECT groupLocator AS Id,'civil' AS decl_type,policyCharacteristicsLocator FROM AW_SRC.socotra.civil_group WITH(NOLOCK)
					UNION ALL
					SELECT groupLocator AS Id,'cancelled' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.imposed_group WITH(NOLOCK)
					UNION ALL
					SELECT groupLocator AS Id,'bankrupt' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.bankrupt_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'insolvent' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.insolvent_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'criminal' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.criminal_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'other' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.other_disclosure_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'conviction' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.driver_alcohol_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'driverrestricted' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.driver_restricted_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'driving' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.driver_traffic_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'insurance' AS decl_type,policyCharacteristicsLocator  FROM AW_SRC.socotra.driver_refused_group WITH(NOLOCK)
				) decl ON decl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
		INNER JOIN #policies_to_load p ON p.policy_locator = pc.policyLocator
WHERE	pc.replacedTimestamp = '1900-01-01 00:00:00.000'
		AND ISNULL(pc.broker_account,'') != 'ALLIEDWBROK_PRDTEST'
) decl_m
WHERE	decl_m.is_current = 1
GROUP BY	
		decl_m.policy_id,
		decl_m.decl_type
		
) AS decl_list PIVOT (MAX(decl_list.decl_cnt) FOR decl_type IN ([civil],[cancelled],[bankrupt],[insolvent],[criminal],[other],[conviction],[driverrestricted],[driving],[insurance]) ) AS pivot_decl
)

UPDATE	sv 
SET		sv.cancellation_cnt = ISNULL(pd.cnt_cancelled ,0),
		sv.bankruptcy_cnt = ISNULL(cnt_bankruptcy,0) ,
		sv.insolvency_cnt = ISNULL(cnt_insolvency,0) ,
		sv.criminal_cnt = ISNULL(cnt_criminal,0) ,
		sv.civil_cnt = ISNULL(cnt_civil,0) ,
		sv.other_cnt = ISNULL(cnt_other, 0) ,
		sv.influence_cnt = ISNULL(cnt_conviction, 0) ,
		sv.suspension_cnt = ISNULL(cnt_driverrestricted,0) ,
		sv.driving_cnt = ISNULL(cnt_driving,0) ,
		sv.declineinsurance_cnt = ISNULL(cnt_insurance,0),

		sv.cancellation_flag = CASE WHEN ISNULL(pd.cnt_cancelled ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.bankruptcy_flag = CASE WHEN ISNULL(pd.cnt_bankruptcy ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.insolvency_flag = CASE WHEN ISNULL(pd.cnt_insolvency ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.criminal_flag = CASE WHEN ISNULL(pd.cnt_criminal,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.civil_flag =  CASE WHEN ISNULL(pd.cnt_civil ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.other_flag = CASE WHEN ISNULL(pd.cnt_other ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.influence_flag = CASE WHEN ISNULL(pd.cnt_conviction ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.suspension_flag = CASE WHEN ISNULL(pd.cnt_driverrestricted ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.driving_flag = CASE WHEN ISNULL(pd.cnt_driving ,0) > 0 THEN 'Y' ELSE 'N' END ,
		sv.declineinsurance_flag = CASE WHEN ISNULL(pd.cnt_insurance ,0) > 0 THEN 'Y' ELSE 'N' END
FROM	AW_SRC.socotra.summary_policy sv
		LEFT JOIN policy_decl pd ON pd.policy_id = sv.policy_id ;

---------------------------------------------------------------------------------------------------------------------------------------------------------------

;WITH claim
AS (
SELECT 
		c.policy_id AS policy_id , 
		COUNT(c.groupLocator) AS fileclaim_cnt,
        SUM(CAST(c.claim_amount AS MONEY)) AS fileclaim_amt,

        SUM(CASE WHEN difference_days <=365 THEN 1 ELSE 0 END)  AS fileclaim_cnt_12,
		SUM(CASE WHEN difference_days <=365 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS fileclaim_amt_12,

        SUM(CASE WHEN difference_days <=1095 THEN 1 ELSE 0 END)  AS fileclaim_cnt_36,
		SUM(CASE WHEN difference_days <=1095 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS fileclaim_amt_36,

		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN 1 ELSE 0 END) AS 	fileclaim_cnt_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_nws ,
		
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND difference_days <=365 THEN 1 ELSE 0 END) AS 	fileclaim_cnt__12_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND difference_days <=365 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_12_nws ,
		
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND difference_days <=1095 THEN 1 ELSE 0 END) AS 	fileclaim_cnt_36_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND difference_days <=1095 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_36_nws
FROM	
		(
		SELECT 
				p.policyDisplayId AS policy_id ,
				pc.policyCharacteristicsLocator, 
				p.originalContractStartTimestamp ,
				c.claim_amount,
				c.claim_loss_date,
				c.claim_fault,
				c.grouplocator,
				DATEDIFF(dd,CONVERT(DATE,claim_loss_date),CONVERT(DATE,originalContractStartTimestamp)) AS difference_days,
				RANK() OVER(PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	AW_SRC.socotra.claims_incurred_group c WITH(NOLOCK)
				INNER JOIN AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyCharacteristicsLocator = c.policyCharacteristicsLocator
				INNER JOIN AW_SRC.socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
				INNER JOIN #policies_to_load pl WITH(NOLOCK) ON pl.policy_locator = pc.policyLocator
		WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
		) AS c
WHERE	c.is_current = 1
GROUP BY	
		c.policy_id
	) 

UPDATE	sv 
SET		
		 sv.fileclaim_flag = CASE WHEN ISNULL(cd.fileclaim_cnt,0) > 0 THEN 'Y' ELSE 'N' END 
		,sv.fileclaim_cnt = ISNULL(cd.fileclaim_cnt,0)
		,sv.fileclaim_amt = ISNULL(cd.fileclaim_amt,0)
		,sv.fileclaim_cnt_12 = ISNULL(cd.fileclaim_cnt_12,0)
		,sv.fileclaim_amt_12 = ISNULL(cd.fileclaim_amt_12,0)
		,sv.fileclaim_cnt_36 = ISNULL(cd.fileclaim_cnt_36,0)
		,sv.fileclaim_amt_36 = ISNULL(cd.fileclaim_amt_36,0)
		,sv.fileclaim_cnt_nws = ISNULL(cd.fileclaim_cnt_nws,0)
		,sv.fileclaim_amt_nws = ISNULL(cd.fileclaim_amt_nws,0)
		,sv.fileclaim_cnt_12_nws = ISNULL(cd.fileclaim_cnt__12_nws,0)
		,sv.fileclaim_amt_12_nws = ISNULL(cd.fileclaim_amt_12_nws,0)
		,sv.fileclaim_cnt_36_nws = ISNULL(cd.fileclaim_cnt_36_nws,0)
		,sv.fileclaim_amt_36_nws = ISNULL(cd.fileclaim_amt_36_nws,0)
FROM	AW_SRC.socotra.summary_policy sv
		LEFT JOIN claim cd ON cd.policy_id = sv.policy_id ;

--Update policy status
UPDATE sp
SET sp.policy_status = CASE
                           WHEN st.bound_flag = 'Y' THEN
                               CASE
                                   WHEN st.modificationName = 'modification.policy.withdraw' THEN
                                       'Withdrawn'
                                   WHEN st.modificationName = 'modification.policy.cancel' THEN
                                       'Cancelled'
                                   ELSE
                                       'Bound'
                               END
                           ELSE
                               CASE
                                   WHEN st.policy_status = 'accept' THEN
                                       'Quote Accepted'
                                   WHEN st.policy_status = 'reject' THEN
                                       'Referral Declined'
                                   WHEN st.policy_status = 'none' THEN
                                       'Referral Required'
                                   WHEN st.policy_status IS NULL THEN
                                       'Referral InProgress'
                               END
                       END
FROM AW_SRC.socotra.summary_policy sp
    INNER JOIN
    (
        SELECT pl.policy_id,
               m.modificationNumber,
               m.modificationName,
               RANK() OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber DESC) AS is_latest,
               ps.policy_status,
               ps.bound_flag
        FROM AW_SRC.socotra.modifications m
            INNER JOIN #policies_to_load pl
                ON pl.policy_locator = m.policyLocator
            LEFT JOIN AW_SRC.socotra.v_policy_status ps
                ON ps.policy_id = pl.policy_id
        WHERE m.modificationName NOT IN ( 'change.policy.bind', 'change.policy.issue' )
    ) st
        ON st.policy_id = sp.policy_id
WHERE st.is_latest = 1;


		--remove dupes(if any) due to bad data
		SELECT policy_id INTO #dupes FROM AW_SRC.socotra.summary_policy WITH(NOLOCK) GROUP BY policy_id HAVING COUNT(*)>1 ;

		DELETE FROM AW_SRC.socotra.summary_policy WHERE policy_id IN (SELECT policy_id FROM #dupes);
	
        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                   FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
			/*Update etl_controller:*/
       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id  
                    
      COMMIT TRANSACTION ;
            
END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH		
