-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_summary_vehicle


CREATE PROCEDURE socotra.usp_load_summary_vehicle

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
TRUNCATE TABLE AW_SRC.socotra.summary_vehicle;

INSERT INTO AW_SRC.socotra.summary_vehicle
	   (a.policy_id,
        a.vehicle_id,
        a.exposurename,
        a.veh_year,
        a.veh_make,
        a.veh_model,
        a.veh_variant,
        a.veh_desc,
        a.nvic2,
        a.veh_usage_1,
        a.veh_address_1,
        a.veh_address_2,
        a.cover_type_1,
        a.si_type_1,
        a.sum_insured_1,
        a.excess_type_1,
        a.excess_amt_1,
        a.ncb_level_1,
        a.downtime,
        a.downtimedeferment,
        a.DowntimeIndemnityPeriod,
        a.DowntimeIndemnityRate,
        a.driver,
        a.gg_highvalue,
        a.gg_kerbweight,
        a.gg_lowvalue,
        a.lattitude,
        a.longitude,
        a.MainDriverDob,
        a.veh_class_1,
        a.veh_radius_1,
        a.vin,
        a.veh_suburb_1,
        a.veh_postcode_1,
        a.veh_state_1,
        a.veh_registration,
        a.veh_notes,
        a.maindriver_yob_1,
        a.vehicle_cnt,
        a.mechanical_flag_1,
        a.registered_flag_1,
        a.rust_flag_1,
        a.hirecar_flag_1,
        a.disability_flag_1,
        a.CreatedTimestamp)
SELECT	a.policy_id,
        a.vehicle_id,
        a.exposurename,
        a.veh_year,
        a.veh_make,
        a.veh_model,
        a.veh_variant,
        a.veh_desc,
        a.nvic2,
        a.veh_usage_1,
        a.veh_address_1,
        a.veh_address_2,
        a.cover_type_1,
        a.si_type_1,
        a.sum_insured_1,
        a.excess_type_1,
        a.excess_amt_1,
        a.ncb_level_1,
        a.downtime,
        a.downtimedeferment,
        a.DowntimeIndemnityPeriod,
        a.DowntimeIndemnityRate,
        a.driver,
        a.gg_highvalue,
        a.gg_kerbweight,
        a.gg_lowvalue,
        a.lattitude,
        a.longitude,
        a.MainDriverDob,
        a.veh_class_1,
        a.veh_radius_1,
        a.vin,
        a.veh_suburb_1,
        a.veh_postcode_1,
        a.veh_state_1,
        a.veh_registration,
        a.veh_notes,
        a.maindriver_yob_1,
        a.vehicle_cnt,
        a.mechanical_flag_1,
        a.registered_flag_1,
        a.rust_flag_1,
        a.hirecar_flag_1,
        a.disability_flag_1,
        a.CreatedTimestamp
FROM 
(
SELECT	
		 p.policyDisplayId AS policy_id
		,e.vehicleid AS vehicle_id
		,e.exposurename AS exposurename

		--vehicle characteristics attributes
		,YEAR(vc.vehicle_year) AS veh_year
        ,UPPER(vc.vehicle_make) AS veh_make
        ,UPPER(vc.vehicle_model) AS veh_model
		,UPPER(vc.vehicle_variant) AS veh_variant
		,vc.vehicle_desc AS veh_desc
		,UPPER(vc.nvic) AS nvic2
		,vc.priv_bus AS veh_usage_1
        ,UPPER(vc.address1) AS veh_address_1
        ,NULL AS veh_address_2 --missing
        ,vc.cover AS cover_type_1
        ,vc.si_type AS si_type_1
        ,CAST(vc.sum_insured AS MONEY) AS sum_insured_1
		,CASE WHEN vc.excess_value = 500 THEN 'Standard' ELSE 'Other' END AS excess_type_1
		,vc.excess_value AS excess_amt_1
        ,vc.ncb AS ncb_level_1
		,vc.downtime
        ,vc.Downtime_Deferment AS downtimedeferment
        ,vc.downtime_indemnity_period AS DowntimeIndemnityPeriod
        ,vc.downtime_indemnity_rate AS DowntimeIndemnityRate
        ,NULL AS driver -- missing
        ,CAST(vc.gg_high_value AS MONEY) AS gg_highvalue
        ,CAST(vc.gg_kerbweight  AS FLOAT) AS gg_kerbweight
        ,CAST(vc.gg_low_value  AS MONEY) AS gg_lowvalue
        ,vc.lattitude
		,vc.longitude
        ,vc.main_driver_dob AS MainDriverDob
        ,vc.vehicle_class AS veh_class_1
		,vc.radius AS veh_radius_1
        ,vc.vin AS vin
        ,UPPER(vc.suburb) AS veh_suburb_1
        ,UPPER(vc.postcode) AS veh_postcode_1
		,UPPER(vc.state) AS veh_state_1
		,UPPER(vc.registration) AS veh_registration
		,vc.vehicle_notes AS veh_notes
		,YEAR(vc.main_driver_dob) AS maindriver_yob_1
		,NULL as vehicle_cnt
		-- flags values
        ,CASE WHEN vc.vehicle_mechanical_q = 'Yes' THEN 'Y' ELSE 'N' END  AS mechanical_flag_1
        ,CASE WHEN vc.vehicle_registered_q = 'Yes' THEN 'Y' ELSE 'N' END AS registered_flag_1 
        ,CASE WHEN vc.vehicle_rust_q = 'Yes' THEN 'Y' ELSE 'N' END AS rust_flag_1
		,CASE WHEN vc.hirecar = 'Yes' THEN 'Y' ELSE 'N' END AS hirecar_flag_1
		,CASE WHEN vc.disability = 'Yes' THEN 'Y' ELSE 'N' END  AS disability_flag_1
		,e.createdTimestamp AS CreatedTimestamp
		,RANK() OVER (PARTITION BY e.exposureLocator ORDER BY vc.startTimestamp DESC) AS is_current
FROM	
		AW_SRC.socotra.exposures e
		INNER JOIN AW_SRC.socotra.exposureCharacteristics vc ON vc.exposureLocator = e.exposureLocator AND vc.policyLocator = e.policyLocator AND vc.replacedTimestamp = '1900-01-01 00:00:00.000'
		INNER JOIN AW_SRC.socotra.policies p ON e.policyLocator = p.policyLocator
		INNER JOIN #policies_to_load pl ON pl.policy_id = p.policyDisplayId
) a 
WHERE a.is_current = 1 ;

---------------------------------------------------------------------------------------------------------------------------------------------------------------
;WITH	premium_policy 
		AS (
		SELECT	pl.policy_id,
				SUM(plc.premium) AS commercial_premium ,
				SUM(plc.technicalPremium) AS technical_premium ,
				COUNT(DISTINCT ec.exposureLocator) AS vehicle_cnt 
		FROM	AW_SRC.socotra.policies p
				INNER JOIN #policies_to_load pl ON pl.policy_locator = p.policyLocator
				INNER JOIN AW_SRC.socotra.perilCharacteristics plc ON plc.policyLocator = p.policyLocator
				INNER JOIN AW_SRC.socotra.exposureCharacteristics ec ON ec.policyLocator = plc.policyLocator AND ec.exposureCharacteristicLocator = plc.exposureCharacteristicsLocator
		WHERE	plc.replacedTimestamp = '1900-01-01 00:00:00.000'
				AND ec.replacedTimestamp = '1900-01-01 00:00:00.000'
		GROUP BY pl.policy_id
			),

		premium_vehicle 
		AS (
		SELECT	e.vehicleId AS vehicle_id,
				SUM(plc.premium) AS commercial_premium ,
				SUM(plc.technicalPremium) AS technical_premium 
		FROM	AW_SRC.socotra.policies p
				INNER JOIN #policies_to_load pl ON pl.policy_locator = p.policyLocator
				INNER JOIN AW_SRC.socotra.perilCharacteristics plc ON plc.policyLocator = p.policyLocator
				INNER JOIN AW_SRC.socotra.exposureCharacteristics ec ON ec.policyLocator = plc.policyLocator AND ec.exposureCharacteristicLocator = plc.exposureCharacteristicsLocator
				INNER JOIN AW_SRC.socotra.exposures e ON e.policyLocator = pl.policy_locator AND e.exposureLocator = ec.exposureLocator
		WHERE	plc.replacedTimestamp = '1900-01-01 00:00:00.000'
				AND ec.replacedTimestamp = '1900-01-01 00:00:00.000'
		GROUP BY e.vehicleId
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
		sv.technical_premium_policy = ISNULL(pr.technical_premium,0) ,
		sv.commercial_premium_vehicle = ISNULL(pv.commercial_premium,0) ,
		sv.technical_premium_vehicle = ISNULL(pv.technical_premium,0) ,
		sv.vehicle_cnt = ISNULL(pr.vehicle_cnt,0),

		sv.bound_flag = ps.bound_flag ,
		sv.quote_flag = ps.quote_flag ,
		sv.declined_flag = ps.declined_flag ,
		sv.referral_flag = ps.referral_flag 
FROM	AW_SRC.socotra.summary_vehicle sv
		LEFT JOIN claim_decline cd ON cd.policyid = sv.policy_id 
		LEFT JOIN premium_policy pr ON pr.policy_id = sv.policy_id
		LEFT JOIN AW_SRC.socotra.v_policy_status ps ON ps.policy_id = sv.policy_id
		LEFT JOIN premium_vehicle pv ON pv.vehicle_id = sv.vehicle_id ;

---------------------------------------------------------------------------------------------------------------------------------------------------------------

;WITH policy_decl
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
(SELECT	p.policyDisplayId AS policy_id,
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
		INNER JOIN AW_SRC.socotra.policies p ON p.policyLocator = pc.policyLocator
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
FROM	AW_SRC.socotra.summary_vehicle sv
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
				p.policydisplayid AS policy_id ,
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
				INNER JOIN AW_SRC.socotra.policies p WITH(NOLOCK) ON p.policylocator = pc.policyLocator
		WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
				AND ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST'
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
FROM	AW_SRC.socotra.summary_vehicle sv
		LEFT JOIN claim cd ON cd.policy_id = sv.policy_id ;

---------------------------------------------------------------------------------------------------------------------------------------------------------------

UPDATE	sv
SET		
		 sv.accessory_type_cnt	= ISNULL(veh_acc.accessory_type_cnt,0)
		,sv.accessory_type_flag_1	= CASE WHEN ISNULL(veh_acc.accessory_type_cnt,0) > 0 THEN 'Y' ELSE 'N' END
		,sv.accessory_type_1	= veh_acc.accessory_type_1
		,sv.accessory_type_2	= veh_acc.accessory_type_2
		,sv.accessory_type_3	= veh_acc.accessory_type_3
		,sv.accessory_type_4	= veh_acc.accessory_type_4
		,sv.accessory_type_5	= veh_acc.accessory_type_5
		,sv.accessory_type_6	= veh_acc.accessory_type_6
		,sv.accessory_type_7	= veh_acc.accessory_type_7
		,sv.accessory_type_8	= veh_acc.accessory_type_8
		,sv.accessory_type_9	= veh_acc.accessory_type_9
		,sv.accessory_type_10	= veh_acc.accessory_type_10
		,sv.accessory_type_11	= veh_acc.accessory_type_11
		,sv.accessory_type_12	= veh_acc.accessory_type_12
		,sv.accessory_type_13	= veh_acc.accessory_type_13
		,sv.accessory_type_14	= veh_acc.accessory_type_14
		,sv.accessory_type_15	= veh_acc.accessory_type_15
		,sv.accessory_type_16	= veh_acc.accessory_type_16
		,sv.accessory_type_17	= veh_acc.accessory_type_17
		,sv.accessory_si_1	= veh_acc.accessory_si_1
		,sv.accessory_si_2	= veh_acc.accessory_si_2
		,sv.accessory_si_3	= veh_acc.accessory_si_3
		,sv.accessory_si_4	= veh_acc.accessory_si_4
		,sv.accessory_si_5	= veh_acc.accessory_si_5
		,sv.accessory_si_6	= veh_acc.accessory_si_6
		,sv.accessory_si_7	= veh_acc.accessory_si_7
		,sv.accessory_si_8	= veh_acc.accessory_si_8
		,sv.accessory_si_9	= veh_acc.accessory_si_9
		,sv.accessory_si_10	= veh_acc.accessory_si_10
		,sv.accessory_si_11	= veh_acc.accessory_si_11
		,sv.accessory_si_12	= veh_acc.accessory_si_12
		,sv.accessory_si_13	= veh_acc.accessory_si_13
		,sv.accessory_si_14	= veh_acc.accessory_si_14
		,sv.accessory_si_15	= veh_acc.accessory_si_15
		,sv.accessory_si_16	= veh_acc.accessory_si_16
		,sv.accessory_si_17	= veh_acc.accessory_si_17
		
		,sv.modification_type_cnt = ISNULL(veh_mod.modification_type_cnt,0)
		,sv.modification_type_flag_1 = CASE WHEN ISNULL(veh_mod.modification_type_cnt,0) > 0 THEN 'Y' ELSE 'N' END
		,sv.modification_type_1 = veh_mod.modification_type_1
		,sv.modification_type_2 = veh_mod.modification_type_2
		,sv.modification_type_3 = veh_mod.modification_type_3
		,sv.modification_type_4 = veh_mod.modification_type_4
		,sv.modification_type_5 = veh_mod.modification_type_5
		,sv.modification_type_6 = veh_mod.modification_type_6
		,sv.modification_type_7 = veh_mod.modification_type_7
		,sv.modification_type_8 = veh_mod.modification_type_8
		,sv.modification_type_9 = veh_mod.modification_type_9
		,sv.modification_type_10 = veh_mod.modification_type_10
		,sv.modification_type_11 = veh_mod.modification_type_11
		,sv.modification_type_12 = veh_mod.modification_type_12
		,sv.modification_type_13 = veh_mod.modification_type_13
		,sv.modification_type_14 = veh_mod.modification_type_14
		,sv.modification_type_15 = veh_mod.modification_type_15
		,sv.modification_type_16 = veh_mod.modification_type_16
		,sv.modification_type_17 = veh_mod.modification_type_17
		,sv.modification_si_1 = veh_mod.modification_si_1
		,sv.modification_si_2 = veh_mod.modification_si_2
		,sv.modification_si_3 = veh_mod.modification_si_3
		,sv.modification_si_4 = veh_mod.modification_si_4
		,sv.modification_si_5 = veh_mod.modification_si_5
		,sv.modification_si_6 = veh_mod.modification_si_6
		,sv.modification_si_7 = veh_mod.modification_si_7
		,sv.modification_si_8 = veh_mod.modification_si_8
		,sv.modification_si_9 = veh_mod.modification_si_9
		,sv.modification_si_10 = veh_mod.modification_si_10
		,sv.modification_si_11 = veh_mod.modification_si_11
		,sv.modification_si_12 = veh_mod.modification_si_12
		,sv.modification_si_13 = veh_mod.modification_si_13
		,sv.modification_si_14 = veh_mod.modification_si_14
		,sv.modification_si_15 = veh_mod.modification_si_15
		,sv.modification_si_16 = veh_mod.modification_si_16
		,sv.modification_si_17 = veh_mod.modification_si_17

		,sv.attachment_type_cnt = ISNULL(veh_att.attachment_type_cnt,0)
		,sv.attachment_type_flag_1 = CASE WHEN ISNULL(veh_att.attachment_type_cnt,0) > 0 THEN 'Y' ELSE 'N' END
		,sv.attachment_type_1 = veh_att.attachment_type_1
		,sv.attachment_type_2 = veh_att.attachment_type_2
		,sv.attachment_type_3 = veh_att.attachment_type_3
		,sv.attachment_type_4 = veh_att.attachment_type_4
		,sv.attachment_type_5 = veh_att.attachment_type_5
		,sv.attachment_type_6 = veh_att.attachment_type_6
		,sv.attachment_type_7 = veh_att.attachment_type_7
		,sv.attachment_type_8 = veh_att.attachment_type_8
		,sv.attachment_type_9 = veh_att.attachment_type_9
		,sv.attachment_type_10 = veh_att.attachment_type_10
		,sv.attachment_type_11 = veh_att.attachment_type_11
		,sv.attachment_type_12 = veh_att.attachment_type_12
		,sv.attachment_type_13 = veh_att.attachment_type_13
		,sv.attachment_type_14 = veh_att.attachment_type_14
		,sv.attachment_type_15 = veh_att.attachment_type_15
		,sv.attachment_type_16 = veh_att.attachment_type_16
		,sv.attachment_type_17 = veh_att.attachment_type_17
		,sv.attachment_si_1 = veh_att.attachment_si_1
		,sv.attachment_si_2 = veh_att.attachment_si_2
		,sv.attachment_si_3 = veh_att.attachment_si_3
		,sv.attachment_si_4 = veh_att.attachment_si_4
		,sv.attachment_si_5 = veh_att.attachment_si_5
		,sv.attachment_si_6 = veh_att.attachment_si_6
		,sv.attachment_si_7 = veh_att.attachment_si_7
		,sv.attachment_si_8 = veh_att.attachment_si_8
		,sv.attachment_si_9 = veh_att.attachment_si_9
		,sv.attachment_si_10 = veh_att.attachment_si_10
		,sv.attachment_si_11 = veh_att.attachment_si_11
		,sv.attachment_si_12 = veh_att.attachment_si_12
		,sv.attachment_si_13 = veh_att.attachment_si_13
		,sv.attachment_si_14 = veh_att.attachment_si_14
		,sv.attachment_si_15 = veh_att.attachment_si_15
		,sv.attachment_si_16 = veh_att.attachment_si_16
		,sv.attachment_si_17 = veh_att.attachment_si_17
		,sv.youngdriver_DOB_cnt = ISNULL(veh_you.youngdriver_cnt,0)
		,sv.youngdriver_DOB_flag_1 = CASE WHEN ISNULL(veh_you.youngdriver_cnt,0)>0 THEN 'Y' ELSE 'N' END
		,sv.youngdriver_DOB_1 = veh_you.youngdriver_DOB_1
		,sv.youngdriver_DOB_2 = veh_you.youngdriver_DOB_2
		,sv.youngdriver_DOB_3 = veh_you.youngdriver_DOB_3
		,sv.youngdriver_DOB_4 = veh_you.youngdriver_DOB_4
		,sv.youngdriver_DOB_5 = veh_you.youngdriver_DOB_5
		,sv.youngdriver_DOB_6 = veh_you.youngdriver_DOB_6
		,sv.youngdriver_DOB_7 = veh_you.youngdriver_DOB_7
		,sv.youngdriver_DOB_8 = veh_you.youngdriver_DOB_8
		,sv.youngdriver_DOB_9 = veh_you.youngdriver_DOB_9
		,sv.youngdriver_DOB_10 = veh_you.youngdriver_DOB_10
		,sv.youngdriver_DOB_11 = veh_you.youngdriver_DOB_11
		,sv.youngdriver_DOB_12 = veh_you.youngdriver_DOB_12
		,sv.youngdriver_DOB_13 = veh_you.youngdriver_DOB_13
		,sv.youngdriver_DOB_14 = veh_you.youngdriver_DOB_14
		,sv.youngdriver_DOB_15 = veh_you.youngdriver_DOB_15
		,sv.youngdriver_DOB_16 = veh_you.youngdriver_DOB_16
		,sv.youngdriver_DOB_17 = veh_you.youngdriver_DOB_17
		,sv.youngdriver_AgeObtain_1 = veh_you.youngdriver_AgeObtain_1
		,sv.youngdriver_AgeObtain_2 = veh_you.youngdriver_AgeObtain_2
		,sv.youngdriver_AgeObtain_3 = veh_you.youngdriver_AgeObtain_3
		,sv.youngdriver_AgeObtain_4 = veh_you.youngdriver_AgeObtain_4
		,sv.youngdriver_AgeObtain_5 = veh_you.youngdriver_AgeObtain_5
		,sv.youngdriver_AgeObtain_6 = veh_you.youngdriver_AgeObtain_6
		,sv.youngdriver_AgeObtain_7 = veh_you.youngdriver_AgeObtain_7
		,sv.youngdriver_AgeObtain_8 = veh_you.youngdriver_AgeObtain_8
		,sv.youngdriver_AgeObtain_9 = veh_you.youngdriver_AgeObtain_9
		,sv.youngdriver_AgeObtain_10 = veh_you.youngdriver_AgeObtain_10
		,sv.youngdriver_AgeObtain_11 = veh_you.youngdriver_AgeObtain_11
		,sv.youngdriver_AgeObtain_12 = veh_you.youngdriver_AgeObtain_12
		,sv.youngdriver_AgeObtain_13 = veh_you.youngdriver_AgeObtain_13
		,sv.youngdriver_AgeObtain_14 = veh_you.youngdriver_AgeObtain_14
		,sv.youngdriver_AgeObtain_15 = veh_you.youngdriver_AgeObtain_15
		,sv.youngdriver_AgeObtain_16 = veh_you.youngdriver_AgeObtain_16
		,sv.youngdriver_AgeObtain_17 = veh_you.youngdriver_AgeObtain_17
		,sv.party_type_cnt = ISNULL(veh_par.party_type_cnt,0)
		,sv.party_type_flag_1 = CASE WHEN ISNULL(veh_par.party_type_cnt,0) > 0 THEN 'Y' ELSE 'N' END	
		,sv.party_type_1 = veh_par.party_type_1
		,sv.party_type_2 = veh_par.party_type_2
		,sv.party_type_3 = veh_par.party_type_3
		,sv.party_type_4 = veh_par.party_type_4
		,sv.party_type_5 = veh_par.party_type_5
		,sv.party_type_6 = veh_par.party_type_6
		,sv.party_type_7 = veh_par.party_type_7
		,sv.party_type_8 = veh_par.party_type_8
		,sv.party_type_9 = veh_par.party_type_9
		,sv.party_type_10 = veh_par.party_type_10
		,sv.party_type_11 = veh_par.party_type_11
		,sv.party_type_12 = veh_par.party_type_12
		,sv.party_type_13 = veh_par.party_type_13
		,sv.party_type_14 = veh_par.party_type_14
		,sv.party_type_15 = veh_par.party_type_15
		,sv.party_type_16 = veh_par.party_type_16
		,sv.party_type_17 = veh_par.party_type_17
		,sv.veh_purpose_cnt = ISNULL(veh_pur.purpose_cnt,0)
		,sv.veh_Purpose_1 = veh_pur.Purpose_1
		,sv.veh_Purpose_2 = veh_pur.Purpose_2
		,sv.veh_Purpose_3 = veh_pur.Purpose_3
		,sv.veh_Purpose_4 = veh_pur.Purpose_4
		,sv.veh_Purpose_5 = veh_pur.Purpose_5
		,sv.veh_Purpose_6 = veh_pur.Purpose_6
		,sv.veh_Purpose_7 = veh_pur.Purpose_7
		,sv.veh_Purpose_8 = veh_pur.Purpose_8
		,sv.veh_Purpose_9 = veh_pur.Purpose_9
		,sv.veh_Purpose_10 = veh_pur.Purpose_10
		,sv.veh_Purpose_11 = veh_pur.Purpose_11
		,sv.veh_Purpose_12 = veh_pur.Purpose_12
		,sv.veh_Purpose_13 = veh_pur.Purpose_13
		,sv.veh_Purpose_14 = veh_pur.Purpose_14
		,sv.veh_Purpose_15 = veh_pur.Purpose_15
		,sv.veh_Purpose_16 = veh_pur.Purpose_16
		,sv.veh_Purpose_17 = veh_pur.Purpose_17
		,sv.accessory_si = ISNULL(veh_acc.accessory_si_total,0)
		,sv.modification_si = ISNULL(veh_mod.modification_si_total,0)
		,sv.attachments_si = ISNULL(veh_att.attachment_si_total,0)
FROM	AW_SRC.socotra.summary_vehicle sv
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_accessories veh_acc ON veh_acc.vehicle_id = sv.vehicle_id
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_modifications veh_mod ON veh_mod.vehicle_id = sv.vehicle_id
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_attachments veh_att ON veh_att.vehicle_id = sv.vehicle_id
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_youngdriver veh_you ON veh_you.vehicle_id = sv.vehicle_id 
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_party veh_par ON veh_par.vehicle_id = sv.vehicle_id
		LEFT JOIN AW_SRC.socotra.v_summary_vehicle_purpose veh_pur ON veh_pur.vehicle_id = sv.vehicle_id ;

		--remove dupes(if any) due to bad data
		SELECT vehicle_id INTO #dupes FROM AW_SRC.socotra.summary_vehicle WITH(NOLOCK) GROUP BY vehicle_id HAVING COUNT(*)>1 ;

		DELETE FROM AW_SRC.socotra.summary_vehicle WHERE vehicle_id IN ( SELECT vehicle_id FROM #dupes );

---------------------------------------------------------------------------------------------------------------------------------------------------------------

	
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
