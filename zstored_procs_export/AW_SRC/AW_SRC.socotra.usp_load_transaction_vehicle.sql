-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_transaction_vehicle


CREATE PROCEDURE socotra.usp_load_transaction_vehicle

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

	--stage the unique policies to be loaded
	--remove AW test  policies
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#policies_to_load'))
	DROP TABLE #policies_to_load; 

	CREATE TABLE #policies_to_load 
	(policy_id VARCHAR(50) NOT NULL,
	 policy_locator VARCHAR(50) NOT NULL
	);

	INSERT INTO #policies_to_load
	SELECT 	DISTINCT 
			p.policyDisplayId AS policy_id,
			p.policyLocator
	FROM	AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK)
			INNER JOIN AW_SRC.socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
			INNER JOIN AW_SRC.socotra.eventStream es WITH(NOLOCK) ON es.locatorValue = pc.policyLocator AND locatorType = 'policyLocator' AND ISNULL(sent_to_pricing,0) = 0
	WHERE	
			ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST';

	CREATE INDEX IX_policy ON #policies_to_load(policy_locator);

	--stage the policy endorsements
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#policy_transactions'))
	DROP TABLE #policy_transactions; 

	CREATE TABLE #policy_transactions 
	(policylocator VARCHAR(50) NOT NULL,
	 policy_id VARCHAR(50) NOT NULL,
     endorsement_name VARCHAR(100),
	 endorsement_number INT,
     endorsement_sequence INT NULL,
	 vehicle_id VARCHAR(50) NOT NULL,
     endorsement_startdate DATETIME,
     endorsement_enddate DATETIME,
	 commercial_premium_policy MONEY,
	 technical_premium_policy MONEY,
	 actual_premium_vehicle MONEY,
	 actual_technicalpremium_vehicle MONEY,
	 commercial_premium_vehicle MONEY,
	 technical_premium_vehicle MONEY,
	 policyCharacteristicsLocator VARCHAR(50),
	 exposurecharacteristicslocator VARCHAR(50),
	 is_latest_policycharacteristics INT ,
	 is_latest_exposurecharacteristics INT 
	);
	
	INSERT INTO	#policy_transactions
	SELECT	
		p.policyLocator ,
		p.policyDisplayId AS policy_id,
		pm.modificationName AS endorsement_name,
		pm.modificationNumber AS endorsement_number,
		NULL AS endorsement_sequence ,
		e.vehicleId AS vehicle_id,
		pm.createdTimestamp AS endorsement_startdate ,
		ISNULL(LEAD(pm.createdTimestamp) OVER (PARTITION BY pm.policyLocator ORDER BY pm.modificationNumber ASC ),'9999-12-31 00:00:00.000') AS endorsement_enddate,
		pm.premiumChange AS commercial_premium_policy,
		0 AS technical_premium_policy,

		ec.premium AS actual_premium_vehicle,
		ec.technicalPremium AS actual_technicalpremium_vehicle,
		ec.premium - 
		LAG(ec.premium) OVER (PARTITION BY p.policyDisplayId,e.vehicleId ORDER BY pm.modificationNumber) AS commercial_premium_policy,
		ec.technicalPremium -
		LAG(ec.technicalPremium) OVER (PARTITION BY p.policyDisplayId,e.vehicleId ORDER BY pm.modificationNumber) AS technical_premium_vehicle,
		ec.policyCharacteristicsLocator,
		ec.exposureCharacteristicsLocator,
		RANK() OVER (PARTITION BY p.policyDisplayId,pm.modificationNumber,e.vehicleId ORDER BY pc.replacedTimestamp ASC,pc.endTimestamp DESC) AS is_latest_policycharacteristics,
		RANK() OVER (PARTITION BY p.policyDisplayId,pm.modificationNumber,e.vehicleId ORDER BY vc.replacedTimestamp ASC,vc.endTimestamp DESC) AS is_latest_exposurecharacteristics
FROM	socotra.perilCharacteristics ec
		INNER JOIN #policies_to_load ptl ON ptl.policy_locator = ec.policyLocator
		LEFT JOIN socotra.perils pl ON pl.perilLocator = ec.perilLocator
		LEFT JOIN socotra.exposures e ON e.exposureLocator = pl.exposureLocator
		LEFT JOIN socotra.modifications pm ON pm.modificationLocator = ec.policyModificationLocator
		LEFT JOIN socotra.policies p ON p.policyLocator = ec.policyLocator
		LEFT JOIN socotra.policyCharacteristics pc ON pc.policyCharacteristicsLocator = ec.policyCharacteristicsLocator
		LEFT JOIN socotra.exposureCharacteristics vc ON vc.exposureCharacteristicLocator = ec.exposureCharacteristicsLocator;

	CREATE INDEX IX_policy_transactions ON #policy_transactions(policy_id,vehicle_id,endorsement_number);

	--SELECT policylocator,endorsement_number,vehicle_id FROM #policy_transactions GROUP BY policylocator,endorsement_number,vehicle_id HAVING COUNT(*)>1
	DELETE #policy_transactions WHERE (is_latest_policycharacteristics > 1 OR is_latest_exposurecharacteristics > 1);
	DELETE #policy_transactions WHERE endorsement_name IN ('change.policy.issue','change.policy.bind');
	
	UPDATE	#policy_transactions
	SET		commercial_premium_vehicle = actual_premium_vehicle ,
			technical_premium_vehicle = actual_technicalpremium_vehicle 
	WHERE	commercial_premium_vehicle IS NULL ;
	
	;WITH tech_premium_upd
	AS (SELECT policylocator,endorsement_number,SUM(technical_premium_vehicle) technical_premium_policy FROM #policy_transactions GROUP BY policylocator,endorsement_number)

	UPDATE pt
	SET		pt.technical_premium_policy = tpu.technical_premium_policy
	FROM	#policy_transactions pt
			INNER JOIN tech_premium_upd tpu ON tpu.policylocator = pt.policylocator AND tpu.endorsement_number = pt.endorsement_number;

	

--clean and reload latest policy changes
TRUNCATE TABLE AW_SRC.socotra.transaction_vehicle;

--step 1 (stage policy endorsments and associate vehicles at each endorsement)
INSERT INTO AW_SRC.socotra.transaction_vehicle
(
    policy_id,
    endorsement_number,
    endorsement_sequence,
    endorsement_name,
    endorsement_start,
    endorsement_end,
    --productname,
	policyCharacteristicsLocator,
	exposureCharacteristicsLocator,
	vehicle_id,
	commercial_premium_policy,
	technical_premium_policy,
	commercial_premium_vehicle,
	technical_premium_vehicle
)
SELECT	e.policy_id,
        e.endorsement_number,
        DENSE_RANK() OVER (PARTITION BY e.policy_id ORDER BY e.endorsement_number ASC) AS endorsement_sequence,
        e.endorsement_name,
        e.endorsement_startdate,
        e.endorsement_enddate,
		--e.product,
        e.policyCharacteristicsLocator,
        e.exposurecharacteristicslocator,
        e.vehicle_id ,
		commercial_premium_policy,
		technical_premium_policy,
		commercial_premium_vehicle,
		technical_premium_vehicle
FROM	#policy_transactions e

--step 2 (update policy attributes)
UPDATE	tv
SET		 tv.policy_start = 	pc.policyStartTimestamp
		,tv.policy_end = 	pc.policyEndTimestamp
		,tv.endorsement_end = CASE WHEN tv.endorsement_name IN ('modification.policy.withdraw' , 'modification.policy.cancel') THEN tv.endorsement_start ELSE tv.endorsement_end END
		,tv.vehicle_cnt = pc.num_vehicles
		,tv.veh_year	=	YEAR(vc.vehicle_year)
		,tv.veh_make	=	UPPER(vc.vehicle_make)
		,tv.veh_model	=	UPPER(vc.vehicle_model)
		,tv.veh_variant	=	UPPER(vc.vehicle_variant)
		,tv.veh_desc	=	vc.vehicle_desc
		,tv.nvic2	=	UPPER(vc.nvic)
		,tv.veh_usage_1	=	vc.priv_bus
		,tv.veh_address_1	=	UPPER(vc.address1)
		,tv.veh_address_2	=	NULL
		,tv.cover_type_1	=	vc.cover
		,tv.si_type_1	=	vc.si_type
		,tv.sum_insured_1	=	CAST(vc.sum_insured AS MONEY)
		,tv.excess_type_1	=	CASE WHEN vc.excess_value = 500 THEN 'Standard' ELSE 'Other' END
		,tv.excess_amt_1	=	vc.excess_value
		,tv.ncb_level_1	=	vc.ncb
		,tv.downtime	=	vc.downtime
		,tv.downtimedeferment	=	vc.Downtime_Deferment
		,tv.DowntimeIndemnityPeriod	=	vc.downtime_indemnity_period
		,tv.DowntimeIndemnityRate	=	vc.downtime_indemnity_rate
		,tv.driver	=	NULL
		,tv.gg_highvalue	=	CAST(vc.gg_high_value AS MONEY)
		,tv.gg_kerbweight	=	CAST(vc.gg_kerbweight AS MONEY)
		,tv.gg_lowvalue	=	CAST(vc.gg_low_value AS MONEY)
		,tv.lattitude	=	vc.lattitude
		,tv.longitude	=	vc.longitude
		,tv.MainDriverDob	=	vc.main_driver_dob
		,tv.veh_class_1	=	vc.vehicle_class
		,tv.veh_radius_1	=	vc.radius
		,tv.vin	=	vc.vin
		,tv.veh_suburb_1	=	UPPER(vc.suburb)
		,tv.veh_postcode_1	=	UPPER(vc.postcode)
		,tv.veh_state_1	=	UPPER(vc.state)
		,tv.veh_registration	=	UPPER(vc.registration)
		,tv.veh_notes	=	vc.vehicle_notes
		,tv.maindriver_yob_1	=	YEAR(vc.main_driver_dob)
		,tv.mechanical_flag_1	=	CASE WHEN vc.vehicle_mechanical_q = 'Yes' THEN 'Y' ELSE 'N' END 
		,tv.registered_flag_1	=	CASE WHEN vc.vehicle_registered_q = 'Yes' THEN 'Y' ELSE 'N' END
		,tv.rust_flag_1	=	CASE WHEN vc.vehicle_rust_q = 'Yes' THEN 'Y' ELSE 'N' END
		,tv.hirecar_flag_1	=	CASE WHEN vc.hirecar = 'Yes' THEN 'Y' ELSE 'N' END
		,tv.disability_flag_1	=	CASE WHEN vc.disability = 'Yes' THEN 'Y' ELSE 'N' END 

FROM	AW_SRC.socotra.transaction_vehicle tv
		INNER JOIN AW_SRC.socotra.policies p ON p.policyDisplayId = tv.policy_id
		INNER JOIN AW_SRC.socotra.policyCharacteristics pc ON pc.policyLocator = p.policyLocator AND tv.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
		INNER JOIN AW_SRC.socotra.exposureCharacteristics vc ON vc.policyLocator = p.policyLocator AND vc.exposureCharacteristicLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN AW_SRC.socotra.occupation o ON o.OccupationName = pc.occupation;

--step 3 (update declarations)
;WITH	declarations AS 
(
SELECT
		 pivot_decl.policycharacteristicslocator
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
SELECT	 pc.policyCharacteristicsLocator AS policycharacteristicslocator
		,decl.decl_type
		,COUNT(decl.Id) AS decl_cnt
FROM	
		AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK)
		INNER JOIN #policies_to_load pl ON pl.policy_locator = pc.policyCharacteristicsLocator
		INNER JOIN (SELECT grouplocator as Id,'civil' AS decl_type,policycharacteristicslocator FROM AW_SRC.socotra.civil_group
					UNION ALL
					SELECT grouplocator as Id,'cancelled' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.imposed_group
					UNION ALL
					SELECT grouplocator as Id,'bankrupt' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.bankrupt_group
					UNION ALL 
					SELECT grouplocator as Id,'insolvent' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.insolvent_group
					UNION ALL 
					SELECT grouplocator as Id,'criminal' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.criminal_group
					UNION ALL 
					SELECT grouplocator as Id,'other' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.other_disclosure_group
					UNION ALL 
					SELECT grouplocator as Id,'conviction' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.driver_alcohol_group
					UNION ALL 
					SELECT grouplocator as Id,'driverrestricted' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.driver_restricted_group
					UNION ALL 
					SELECT grouplocator as Id,'driving' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.driver_traffic_group
					UNION ALL 
					SELECT grouplocator as Id,'insurance' AS decl_type,policycharacteristicslocator  FROM AW_SRC.socotra.driver_refused_group
				  ) decl ON decl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
GROUP BY	pc.policyCharacteristicsLocator,
			decl.decl_type
		
) AS decl_list 
PIVOT (MAX(decl_list.decl_cnt) FOR decl_type IN ([civil],[cancelled],[bankrupt],[insolvent],[criminal],[other],[conviction],[driverrestricted],[driving],[insurance]) ) AS pivot_decl
),

		claim_incurred
AS (
SELECT 
		pc.policyCharacteristicsLocator AS policycharacteristicslocator,
		COUNT(c.groupLocator) AS fileclaim_cnt,
        SUM(CAST(c.Claim_Amount AS MONEY)) AS fileclaim_amt,
        
		SUM(CASE WHEN DATEADD(YY,-1,p.originalContractStartTimestamp) < c.claim_loss_date THEN 1 ELSE 0 END)  AS fileclaim_cnt_12,
		SUM(CASE WHEN DATEADD(YY,-1,p.originalContractStartTimestamp) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END)AS fileclaim_amt_12,
        SUM(CASE WHEN DATEADD(YY,-3,p.originalContractStartTimestamp) < c.claim_loss_date THEN 1 ELSE 0 END)  AS fileclaim_cnt_36,
		SUM(CASE WHEN DATEADD(YY,-3,p.originalContractStartTimestamp) < c.claim_loss_date THEN c.claim_amount ELSE 0 END) AS fileclaim_amt_36,

		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN 1 ELSE 0 END) AS 	fileclaim_cnt_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN c.Claim_Amount ELSE 0 END) AS fileclaim_amt_nws ,
		
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-1,p.originalContractStartTimestamp) < c.claim_loss_date THEN 1 ELSE 0 END) AS 	fileclaim_cnt__12_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-1,p.originalContractStartTimestamp) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END) AS 	fileclaim_amt_12_nws ,

		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-3,p.originalContractStartTimestamp) < c.claim_loss_date THEN 1 ELSE 0 END) AS 	fileclaim_cnt_36_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-3,p.originalContractStartTimestamp) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END) AS 	fileclaim_amt_36_nws 
FROM	AW_SRC.socotra.claims_incurred_group c WITH(NOLOCK)
		INNER JOIN AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK) ON c.policyLocator = pc.policyLocator 
																	AND c.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
		INNER JOIN AW_SRC.socotra.policies p ON p.policyLocator = pc.policyLocator
		INNER JOIN #policies_to_load pl ON pl.policy_locator = pc.policyLocator
GROUP BY
		pc.policyCharacteristicsLocator
	),	
		claim_decline
		AS (
		SELECT 
				pc.policyCharacteristicsLocator AS policycharacteristicslocator,
				COUNT(c.groupLocator) AS declineclaim_cnt ,
				SUM(CAST(c.claim_declined_amount AS MONEY)) AS declineclaim_amt
		FROM	AW_SRC.socotra.claims_declined_group c WITH(NOLOCK)
				LEFT JOIN AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyLocator = c.policyLocator AND pc.policyCharacteristicsLocator = c.policyCharacteristicsLocator
				INNER JOIN #policies_to_load pl ON pl.policy_locator = pc.policyLocator
		GROUP BY
				pc.policyCharacteristicsLocator
			)

UPDATE	tv 
SET		tv.civil_flag = 	CASE WHEN ISNULL(d.cnt_civil ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.cancellation_flag = 			CASE WHEN ISNULL(d.cnt_cancelled ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.bankruptcy_flag = 			CASE WHEN ISNULL(d.cnt_bankruptcy ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.insolvency_flag = 			CASE WHEN ISNULL(d.cnt_insolvency ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.criminal_flag = 			CASE WHEN ISNULL(d.cnt_criminal ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.other_flag = 			CASE WHEN ISNULL(d.cnt_other ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.influence_flag = 			CASE WHEN ISNULL(d.cnt_conviction ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.suspension_flag = 			CASE WHEN ISNULL(d.cnt_driverrestricted ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.driving_flag = 			CASE WHEN ISNULL(d.cnt_driving ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.declineinsurance_flag = 			CASE WHEN ISNULL(d.cnt_insurance ,0) > 0 THEN 'Y' ELSE 'N' END ,

		tv.civil_cnt = ISNULL(d.cnt_civil ,0) ,
		tv.cancellation_cnt = 		ISNULL(d.cnt_cancelled ,0) ,
		tv.bankruptcy_cnt = 		ISNULL(d.cnt_bankruptcy ,0) ,
		tv.insolvency_cnt = 		ISNULL(d.cnt_insolvency ,0) ,
		tv.criminal_cnt = 		ISNULL(d.cnt_criminal ,0) ,
		tv.other_cnt = 		ISNULL(d.cnt_other ,0) ,
		tv.influence_cnt = 		ISNULL(d.cnt_conviction ,0) ,
		tv.suspension_cnt = 		ISNULL(d.cnt_driverrestricted ,0), 
		tv.driving_cnt = 		ISNULL(d.cnt_driving ,0) ,
		tv.declineinsurance_cnt = 		ISNULL(d.cnt_insurance ,0) ,

		tv.fileclaim_flag = CASE WHEN ISNULL(ci.fileclaim_cnt,0) > 0 THEN 'Y' ELSE 'N' END ,
		tv.fileclaim_cnt = ISNULL(ci.fileclaim_cnt,0),
		tv.fileclaim_amt = ISNULL(ci.fileclaim_amt,0),
		tv.fileclaim_cnt_12 = ISNULL(ci.fileclaim_cnt_12,0),
		tv.fileclaim_amt_12 = ISNULL(ci.fileclaim_amt_12,0),
		tv.fileclaim_cnt_36 = ISNULL(ci.fileclaim_cnt_36,0),
		tv.fileclaim_amt_36 = ISNULL(ci.fileclaim_amt_36,0),
		tv.fileclaim_cnt_nws = ISNULL(ci.fileclaim_cnt_nws,0),
		tv.fileclaim_amt_nws = ISNULL(ci.fileclaim_amt_nws,0),
		tv.fileclaim_cnt_12_nws = ISNULL(ci.fileclaim_cnt__12_nws,0),
		tv.fileclaim_amt_12_nws = ISNULL(ci.fileclaim_amt_12_nws,0),
		tv.fileclaim_cnt_36_nws = ISNULL(ci.fileclaim_cnt_36_nws,0),
		tv.fileclaim_amt_36_nws = ISNULL(ci.fileclaim_amt_36_nws,0),
		tv.declineclaim_amt = ISNULL(cd.declineclaim_amt,0) ,
		tv.declineclaim_cnt = ISNULL(cd.declineclaim_cnt,0) ,
		tv.declineclaim_flag = CASE WHEN cd.policycharacteristicslocator IS NOT NULL THEN 'Y' ELSE 'N' END


FROM	AW_SRC.socotra.transaction_vehicle tv
		LEFT JOIN declarations d ON d.policycharacteristicslocator = tv.policyCharacteristicsLocator
		LEFT JOIN claim_incurred ci ON ci.policycharacteristicslocator = tv.policyCharacteristicsLocator 
		LEFT JOIN claim_decline cd ON cd.policycharacteristicslocator = tv.policyCharacteristicsLocator ;

--step 4 (update vehicle metrics)
UPDATE	tv
SET		 tv.accessory_type_cnt	=	ISNULL(va.accessory_type_cnt,0)
		,tv.accessory_type_flag_1	=	CASE WHEN ISNULL(va.accessory_type_cnt,0) =0 THEN 'N' ELSE 'Y' END
		,tv.accessory_type_1	=	va.accessory_type_1
		,tv.accessory_type_2	=	va.accessory_type_2
		,tv.accessory_type_3	=	va.accessory_type_3
		,tv.accessory_type_4	=	va.accessory_type_4
		,tv.accessory_type_5	=	va.accessory_type_5
		,tv.accessory_type_6	=	va.accessory_type_6
		,tv.accessory_type_7	=	va.accessory_type_7
		,tv.accessory_type_8	=	va.accessory_type_8
		,tv.accessory_type_9	=	va.accessory_type_9
		,tv.accessory_type_10	=	va.accessory_type_10
		,tv.accessory_type_11	=	va.accessory_type_11
		,tv.accessory_type_12	=	va.accessory_type_12
		,tv.accessory_type_13	=	va.accessory_type_13
		,tv.accessory_type_14	=	va.accessory_type_14
		,tv.accessory_type_15	=	va.accessory_type_15
		,tv.accessory_type_16	=	va.accessory_type_16
		,tv.accessory_type_17	=	va.accessory_type_17
		,tv.accessory_si_1	=	va.accessory_si_1
		,tv.accessory_si_2	=	va.accessory_si_2
		,tv.accessory_si_3	=	va.accessory_si_3
		,tv.accessory_si_4	=	va.accessory_si_4
		,tv.accessory_si_5	=	va.accessory_si_5
		,tv.accessory_si_6	=	va.accessory_si_6
		,tv.accessory_si_7	=	va.accessory_si_7
		,tv.accessory_si_8	=	va.accessory_si_8
		,tv.accessory_si_9	=	va.accessory_si_9
		,tv.accessory_si_10	=	va.accessory_si_10
		,tv.accessory_si_11	=	va.accessory_si_11
		,tv.accessory_si_12	=	va.accessory_si_12
		,tv.accessory_si_13	=	va.accessory_si_13
		,tv.accessory_si_14	=	va.accessory_si_14
		,tv.accessory_si_15	=	va.accessory_si_15
		,tv.accessory_si_16	=	va.accessory_si_16
		,tv.accessory_si_17	=	va.accessory_si_17

		,tv.modification_type_cnt	=	ISNULL(vm.modification_type_cnt,0)
		,tv.modification_type_flag_1	=	CASE WHEN ISNULL(vm.modification_type_cnt,0)=0 THEN 'N' ELSE 'Y' END
		,tv.modification_type_1	=	vm.modification_type_1
		,tv.modification_type_2	=	vm.modification_type_2
		,tv.modification_type_3	=	vm.modification_type_3
		,tv.modification_type_4	=	vm.modification_type_4
		,tv.modification_type_5	=	vm.modification_type_5
		,tv.modification_type_6	=	vm.modification_type_6
		,tv.modification_type_7	=	vm.modification_type_7
		,tv.modification_type_8	=	vm.modification_type_8
		,tv.modification_type_9	=	vm.modification_type_9
		,tv.modification_type_10	=	vm.modification_type_10
		,tv.modification_type_11	=	vm.modification_type_11
		,tv.modification_type_12	=	vm.modification_type_12
		,tv.modification_type_13	=	vm.modification_type_13
		,tv.modification_type_14	=	vm.modification_type_14
		,tv.modification_type_15	=	vm.modification_type_15
		,tv.modification_type_16	=	vm.modification_type_16
		,tv.modification_type_17	=	vm.modification_type_17
		,tv.modification_si_1	=	vm.modification_si_1
		,tv.modification_si_2	=	vm.modification_si_2
		,tv.modification_si_3	=	vm.modification_si_3
		,tv.modification_si_4	=	vm.modification_si_4
		,tv.modification_si_5	=	vm.modification_si_5
		,tv.modification_si_6	=	vm.modification_si_6
		,tv.modification_si_7	=	vm.modification_si_7
		,tv.modification_si_8	=	vm.modification_si_8
		,tv.modification_si_9	=	vm.modification_si_9
		,tv.modification_si_10	=	vm.modification_si_10
		,tv.modification_si_11	=	vm.modification_si_11
		,tv.modification_si_12	=	vm.modification_si_12
		,tv.modification_si_13	=	vm.modification_si_13
		,tv.modification_si_14	=	vm.modification_si_14
		,tv.modification_si_15	=	vm.modification_si_15
		,tv.modification_si_16	=	vm.modification_si_16
		,tv.modification_si_17	=	vm.modification_si_17

		,tv.attachment_type_cnt	=	ISNULL(vat.attachment_type_cnt,0)
		,tv.attachment_type_flag_1	=	CASE WHEN ISNULL(vat.attachment_type_cnt,0)=0 THEN 'N' ELSE 'Y' END
		,tv.attachment_type_1	=	vat.attachment_type_1
		,tv.attachment_type_2	=	vat.attachment_type_2
		,tv.attachment_type_3	=	vat.attachment_type_3
		,tv.attachment_type_4	=	vat.attachment_type_4
		,tv.attachment_type_5	=	vat.attachment_type_5
		,tv.attachment_type_6	=	vat.attachment_type_6
		,tv.attachment_type_7	=	vat.attachment_type_7
		,tv.attachment_type_8	=	vat.attachment_type_8
		,tv.attachment_type_9	=	vat.attachment_type_9
		,tv.attachment_type_10	=	vat.attachment_type_10
		,tv.attachment_type_11	=	vat.attachment_type_11
		,tv.attachment_type_12	=	vat.attachment_type_12
		,tv.attachment_type_13	=	vat.attachment_type_13
		,tv.attachment_type_14	=	vat.attachment_type_14
		,tv.attachment_type_15	=	vat.attachment_type_15
		,tv.attachment_type_16	=	vat.attachment_type_16
		,tv.attachment_type_17	=	vat.attachment_type_17
		,tv.attachment_si_1	=	vat.attachment_si_1
		,tv.attachment_si_2	=	vat.attachment_si_2
		,tv.attachment_si_3	=	vat.attachment_si_3
		,tv.attachment_si_4	=	vat.attachment_si_4
		,tv.attachment_si_5	=	vat.attachment_si_5
		,tv.attachment_si_6	=	vat.attachment_si_6
		,tv.attachment_si_7	=	vat.attachment_si_7
		,tv.attachment_si_8	=	vat.attachment_si_8
		,tv.attachment_si_9	=	vat.attachment_si_9
		,tv.attachment_si_10	=	vat.attachment_si_10
		,tv.attachment_si_11	=	vat.attachment_si_11
		,tv.attachment_si_12	=	vat.attachment_si_12
		,tv.attachment_si_13	=	vat.attachment_si_13
		,tv.attachment_si_14	=	vat.attachment_si_14
		,tv.attachment_si_15	=	vat.attachment_si_15
		,tv.attachment_si_16	=	vat.attachment_si_16
		,tv.attachment_si_17	=	vat.attachment_si_17

		,tv.youngdriver_DOB_cnt	=	ISNULL(vd.youngdriver_cnt,0)
		,tv.youngdriver_DOB_flag_1	=	CASE WHEN ISNULL(vd.youngdriver_cnt,0)=0 THEN 'N' ELSE 'Y' END
		,tv.youngdriver_DOB_1	=	vd.youngdriver_DOB_1
		,tv.youngdriver_DOB_2	=	vd.youngdriver_DOB_2
		,tv.youngdriver_DOB_3	=	vd.youngdriver_DOB_3
		,tv.youngdriver_DOB_4	=	vd.youngdriver_DOB_4
		,tv.youngdriver_DOB_5	=	vd.youngdriver_DOB_5
		,tv.youngdriver_DOB_6	=	vd.youngdriver_DOB_6
		,tv.youngdriver_DOB_7	=	vd.youngdriver_DOB_7
		,tv.youngdriver_DOB_8	=	vd.youngdriver_DOB_8
		,tv.youngdriver_DOB_9	=	vd.youngdriver_DOB_9
		,tv.youngdriver_DOB_10	=	vd.youngdriver_DOB_10
		,tv.youngdriver_DOB_11	=	vd.youngdriver_DOB_11
		,tv.youngdriver_DOB_12	=	vd.youngdriver_DOB_12
		,tv.youngdriver_DOB_13	=	vd.youngdriver_DOB_13
		,tv.youngdriver_DOB_14	=	vd.youngdriver_DOB_14
		,tv.youngdriver_DOB_15	=	vd.youngdriver_DOB_15
		,tv.youngdriver_DOB_16	=	vd.youngdriver_DOB_16
		,tv.youngdriver_DOB_17	=	vd.youngdriver_DOB_17
		,tv.youngdriver_AgeObtain_1	=	vd.youngdriver_AgeObtain_1
		,tv.youngdriver_AgeObtain_2	=	vd.youngdriver_AgeObtain_2
		,tv.youngdriver_AgeObtain_3	=	vd.youngdriver_AgeObtain_3
		,tv.youngdriver_AgeObtain_4	=	vd.youngdriver_AgeObtain_4
		,tv.youngdriver_AgeObtain_5	=	vd.youngdriver_AgeObtain_5
		,tv.youngdriver_AgeObtain_6	=	vd.youngdriver_AgeObtain_6
		,tv.youngdriver_AgeObtain_7	=	vd.youngdriver_AgeObtain_7
		,tv.youngdriver_AgeObtain_8	=	vd.youngdriver_AgeObtain_8
		,tv.youngdriver_AgeObtain_9	=	vd.youngdriver_AgeObtain_9
		,tv.youngdriver_AgeObtain_10	=	vd.youngdriver_AgeObtain_10
		,tv.youngdriver_AgeObtain_11	=	vd.youngdriver_AgeObtain_11
		,tv.youngdriver_AgeObtain_12	=	vd.youngdriver_AgeObtain_12
		,tv.youngdriver_AgeObtain_13	=	vd.youngdriver_AgeObtain_13
		,tv.youngdriver_AgeObtain_14	=	vd.youngdriver_AgeObtain_14
		,tv.youngdriver_AgeObtain_15	=	vd.youngdriver_AgeObtain_15
		,tv.youngdriver_AgeObtain_16	=	vd.youngdriver_AgeObtain_16
		,tv.youngdriver_AgeObtain_17	=	vd.youngdriver_AgeObtain_17

		,tv.party_type_cnt	=	ISNULL(vp.party_type_cnt,0)
		,tv.party_type_flag_1	=	CASE WHEN ISNULL(vp.party_type_cnt,0)=0 THEN 'N' ELSE 'Y' END
		,tv.party_type_1	=	vp.party_type_1
		,tv.party_type_2	=	vp.party_type_2
		,tv.party_type_3	=	vp.party_type_3
		,tv.party_type_4	=	vp.party_type_4
		,tv.party_type_5	=	vp.party_type_5
		,tv.party_type_6	=	vp.party_type_6
		,tv.party_type_7	=	vp.party_type_7
		,tv.party_type_8	=	vp.party_type_8
		,tv.party_type_9	=	vp.party_type_9
		,tv.party_type_10	=	vp.party_type_10
		,tv.party_type_11	=	vp.party_type_11
		,tv.party_type_12	=	vp.party_type_12
		,tv.party_type_13	=	vp.party_type_13
		,tv.party_type_14	=	vp.party_type_14
		,tv.party_type_15	=	vp.party_type_15
		,tv.party_type_16	=	vp.party_type_16
		,tv.party_type_17	=	vp.party_type_17

		,tv.veh_purpose_cnt	=	ISNULL(vpu.purpose_cnt,0)
		,tv.veh_Purpose_1	=	vpu.Purpose_1
		,tv.veh_Purpose_2	=	vpu.Purpose_2
		,tv.veh_Purpose_3	=	vpu.Purpose_3
		,tv.veh_Purpose_4	=	vpu.Purpose_4
		,tv.veh_Purpose_5	=	vpu.Purpose_5
		,tv.veh_Purpose_6	=	vpu.Purpose_6
		,tv.veh_Purpose_7	=	vpu.Purpose_7
		,tv.veh_Purpose_8	=	vpu.Purpose_8
		,tv.veh_Purpose_9	=	vpu.Purpose_9
		,tv.veh_Purpose_10	=	vpu.Purpose_10
		,tv.veh_Purpose_11	=	vpu.Purpose_11
		,tv.veh_Purpose_12	=	vpu.Purpose_12
		,tv.veh_Purpose_13	=	vpu.Purpose_13
		,tv.veh_Purpose_14	=	vpu.Purpose_14
		,tv.veh_Purpose_15	=	vpu.Purpose_15
		,tv.veh_Purpose_16	=	vpu.Purpose_15
		,tv.veh_Purpose_17	=	vpu.Purpose_15

		,accessory_si = ISNULL(va.accessory_si_total,0)
		,modification_si = ISNULL(vm.modification_si_total,0)
		,attachments_si = ISNULL(vat.attachment_si_total,0)

FROM	AW_SRC.socotra.transaction_vehicle tv
		LEFT JOIN socotra.v_transaction_vehicle_accessories va ON va.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN socotra.v_transaction_vehicle_attachment vat ON vat.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN socotra.v_transaction_vehicle_modification vm ON vm.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN socotra.v_transaction_vehicle_interestedparty vp ON vp.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN socotra.v_transaction_vehicle_youngdriver vd ON vd.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator
		LEFT JOIN socotra.v_transaction_vehicle_purpose vpu ON vpu.exposureCharacteristicsLocator = tv.exposureCharacteristicsLocator ;

UPDATE	AW_SRC.socotra.transaction_vehicle
SET		technical_premium_policy = 0.00,
		commercial_premium_vehicle = 0.00,
		technical_premium_vehicle = 0.00
WHERE	commercial_premium_policy = 0.00 
		AND endorsement_number > 0;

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
