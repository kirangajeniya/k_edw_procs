-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_load_transaction_policy


CREATE PROCEDURE socotra.usp_load_transaction_policy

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

	CREATE INDEX IX_policy ON #policies_to_load(policy_locator);


	INSERT INTO #policies_to_load
	SELECT 	DISTINCT 
			p.policyDisplayId AS policy_id,
			p.policyLocator
	FROM	AW_SRC.socotra.policyCharacteristics pc WITH(NOLOCK)
			INNER JOIN AW_SRC.socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
			INNER JOIN AW_SRC.socotra.eventStream es WITH(NOLOCK) ON es.locatorValue = pc.policyLocator AND locatorType = 'policyLocator' AND ISNULL(sent_to_pricing,0) = 0
	WHERE	
			ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST';
	

	--Stage the distinct policy, endorsements
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#modifications'))
	DROP TABLE #modifications; 

	SELECT	m.policyLocator,
			m.modificationNumber,
			m.modificationName,
			em.exposureLocator,
			m.newPolicyCharacteristicsLocator,
			em.newExposureCharacteristicsLocator,
			m.createdTimestamp,
			CAST(0 AS MONEY) AS technical_premium
	INTO	#modifications
	FROM	socotra.modifications m
			INNER JOIN #policies_to_load pl ON pl.policy_locator = m.policyLocator
			LEFT JOIN socotra.exposureModifications em ON m.modificationLocator = em.policyModificationLocator
	WHERE	m.modificationName NOT IN ('change.policy.bind','change.policy.issue')

	DECLARE @policylocator VARCHAR(50)
	DECLARE @modificationnumber INT 
	DECLARE @exposurelocator VARCHAR(50)
	DECLARE @createdtimestamp DATETIME

	WHILE EXISTS (SELECT 1 FROM #modifications WHERE newPolicyCharacteristicsLocator IS NULL)
	BEGIN
			SELECT TOP 1 @policylocator = policyLocator,@modificationnumber = modificationNumber,@exposurelocator = exposureLocator,@createdtimestamp = createdTimestamp FROM #modifications WHERE newPolicyCharacteristicsLocator IS NULL

			UPDATE	#modifications
			SET		newPolicyCharacteristicsLocator = (SELECT	TOP 1 
																ec.policyCharacteristicsLocator
														FROM	socotra.policyCharacteristics ec
														WHERE	ec.policyLocator = @policylocator
																AND ec.createdTimestamp <= @createdtimestamp
														ORDER BY ec.createdTimestamp DESC
														)
			WHERE
					policyLocator = @policylocator
					AND exposureLocator = @exposurelocator
					AND modificationNumber = @modificationnumber
					AND newPolicyCharacteristicsLocator IS NULL;

	END


	WHILE EXISTS (SELECT 1 FROM #modifications WHERE newExposureCharacteristicsLocator IS NULL)
	BEGIN
			SELECT TOP 1 @policylocator = policyLocator,@modificationnumber = modificationNumber,@exposurelocator = exposureLocator,@createdtimestamp = createdTimestamp FROM #modifications WHERE newExposureCharacteristicsLocator IS NULL

			UPDATE	#modifications
			SET		newExposureCharacteristicsLocator = (SELECT	TOP 1 ec.exposureCharacteristicLocator
												FROM	socotra.exposureCharacteristics ec
												WHERE	ec.exposureLocator = @exposurelocator
														AND ec.createdTimestamp <= @createdtimestamp
												ORDER BY ec.createdTimestamp DESC)
			WHERE
					policyLocator = @policylocator
					AND exposureLocator = @exposurelocator
					AND modificationNumber = @modificationnumber
					AND newExposureCharacteristicsLocator IS NULL

	END

	/*SELECT	
			pl.policy_id,
			m.modificationNumber,
			e.vehicleId,
			ISNULL(pm.premium,0) -
			ISNULL(LAG(pm.premium) OVER (PARTITION BY e.policyLocator,e.vehicleId ORDER BY m.modificationNumber),0) AS movement_premium ,

			ISNULL(pm.technicalPremium,0) -
			ISNULL(LAG(pm.technicalPremium) OVER (PARTITION BY e.policyLocator,e.vehicleId ORDER BY m.modificationNumber),0) AS movement_technicalpremium
	INTO	#movement_premium
	FROM	socotra.modifications m
			INNER JOIN #policies_to_load pl ON pl.policy_locator = m.policyLocator
			LEFT JOIN socotra.exposureModifications em ON m.modificationLocator = em.policyModificationLocator
			LEFT JOIN socotra.exposures e ON e.exposureLocator = em.exposureLocator
			LEFT JOIN socotra.perilCharacteristics pm ON m.newPolicyCharacteristicsLocator = pm.policyCharacteristicsLocator AND pm.exposureCharacteristicsLocator = em.newExposureCharacteristicsLocator
	WHERE	m.modificationName NOT IN ('change.policy.bind','change.policy.issue')*/




--clean and reload latest policy changes
TRUNCATE TABLE AW_SRC.socotra.transaction_policy;

--step 1 (stage policy & endorsements)
INSERT INTO AW_SRC.socotra.transaction_policy
(
    policy_id,
    endorsement_number,
    endorsement_sequence,
    endorsement_name,
    endorsement_startdate,
    endorsement_enddate,
    Product,
	policyCharacteristicsLocator,
	commercial_premium_policy
)

SELECT	p.policyDisplayId AS policy_id,
		modificationNumber AS endorsement_number,
		RANK() OVER (PARTITION BY m.PolicyLocator ORDER BY m.modificationNumber ASC ) AS endorsement_sequence,
		modificationName AS endorsement_name,
		m.createdTimestamp AS endorsement_startdate,
		ISNULL(LEAD(m.createdTimestamp) OVER (PARTITION BY m.policyLocator ORDER BY m.modificationNumber ASC ),'9999-12-31 00:00:00.000') AS endorsement_enddate,
		p.productName AS product,
		m.newPolicyCharacteristicsLocator AS policyCharacteristicsLocator,
		m.premiumChange AS commercial_premium_policy
FROM	socotra.modifications m 
		INNER JOIN socotra.policies p ON p.policyLocator = m.policyLocator
		INNER JOIN #policies_to_load pl ON pl.policy_locator = m.policyLocator
WHERE	m.modificationName NOT IN ('change.policy.bind','change.policy.issue');

UPDATE	tp
SET		tp.policyCharacteristicsLocator = m.newPolicyCharacteristicsLocator
FROM	AW_SRC.socotra.transaction_policy tp
		INNER JOIN #policies_to_load pl ON pl.policy_id = tp.policy_id
		LEFT JOIN #modifications m ON m.policyLocator = pl.policy_locator AND m.modificationNumber = tp.endorsement_number
WHERE	
		tp.policyCharacteristicsLocator IS NULL;

WITH technical_premium AS 
(	SELECT	a.policyLocator,
			a.modificationNumber,
			SUM(a.technical_premium_movement) AS technical_premium_movement
	FROM 
	(
	SELECT	m.policyLocator,
			m.modificationNumber,
			m.exposureLocator,
			(ISNULL(pm.technicalPremium,0) -
			ISNULL(LAG(pm.technicalPremium) OVER (PARTITION BY m.policyLocator,m.exposureLocator ORDER BY m.modificationNumber),0)
			) AS technical_premium_movement
	FROM	#modifications m
			LEFT JOIN socotra.perilCharacteristics pm ON m.policyLocator = pm.policyLocator
														 AND m.newPolicyCharacteristicsLocator = pm.policyCharacteristicsLocator 
														 AND pm.exposureCharacteristicsLocator = m.newExposureCharacteristicsLocator
	) a 	GROUP BY a.policyLocator,a.modificationNumber
)

UPDATE	tp
SET		tp.technical_premium_policy  = tech.technical_premium_movement
FROM	AW_SRC.socotra.transaction_policy tp
		INNER JOIN #policies_to_load pl ON pl.policy_id = tp.policy_id
		INNER JOIN technical_premium tech ON tech.policyLocator = pl.policy_locator AND tech.modificationNumber = tp.endorsement_number;

--step 2 (update policy attributes)
UPDATE	tp
SET		 tp.policy_start = 	pc.policyStartTimestamp
		,tp.policy_end = 	pc.policyEndTimestamp
		,tp.insured_name = 	UPPER(pc.insured)
		,tp.insured_address1 = 	pc.address1
		,tp.insured_address2 = 	pc.address2
		,tp.policy_suburb = 	pc.suburb
		,tp.policy_state = 	UPPER(pc.state)
		,tp.policy_postalcode = 	UPPER(pc.Postcode)
		,tp.gnaf_id = 	pc.gnaf_id
		,tp.occupation = 	pc.Occupation
		,tp.broker_id = 	pc.broker_id
		,tp.broker_firstname = 	UPPER(pc.broker_firstname)
		,tp.broker_lastname = 	UPPER(pc.Broker_Lastname)
		,tp.is_holdingbroker = 	pc.holding_broker_q
		,tp.broker_email = 	pc.broker_email
		,tp.broker_fax = 	pc.broker_fax
		,tp.broker_mobile = 	pc.Broker_Mobile
		,tp.broker_phone = 	pc.Broker_Phone
		,tp.holding_uw = 	UPPER(pc.holding_uw)
		,tp.installment_flag = 	CASE WHEN pc.installments = 'Yes' THEN 'Y' ELSE 'N' END
		,tp.itc_percent = pc.itc_percentage
		,tp.stampduty_flag = pc.stamp_exemption
		,tp.vehicle_cnt = pc.num_vehicles
		,tp.occupationcode = o.OccupationCode
		,tp.prem_adjustment = NULLIF(pc.prem_adjustment,'')
		,tp.comm_adjustment = NULLIF(pc.comm_adjustment,'')
FROM	AW_SRC.socotra.transaction_policy tp
		INNER JOIN AW_SRC.socotra.policies p ON p.policyDisplayId = tp.policy_id
		INNER JOIN AW_SRC.socotra.policyCharacteristics pc ON pc.policyLocator = p.policyLocator AND tp.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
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
        
		SUM(CASE WHEN DATEADD(YY,-1,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN 1 ELSE 0 END)  AS fileclaim_cnt_12,
		SUM(CASE WHEN DATEADD(YY,-1,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END)AS fileclaim_amt_12,
        SUM(CASE WHEN DATEADD(YY,-3,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN 1 ELSE 0 END)  AS fileclaim_cnt_36,
		SUM(CASE WHEN DATEADD(YY,-3,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN c.claim_amount ELSE 0 END) AS fileclaim_amt_36,

		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN 1 ELSE 0 END) AS 	fileclaim_cnt_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN c.Claim_Amount ELSE 0 END) AS fileclaim_amt_nws ,
		
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-1,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN 1 ELSE 0 END) AS 	fileclaim_cnt__12_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-1,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END) AS 	fileclaim_amt_12_nws ,

		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-3,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN 1 ELSE 0 END) AS 	fileclaim_cnt_36_nws ,
		SUM(CASE WHEN c.Claim_Fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEADD(YY,-3,CONVERT(DATE,p.originalContractStartTimestamp)) < c.claim_loss_date THEN c.Claim_Amount ELSE 0 END) AS 	fileclaim_amt_36_nws 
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

UPDATE	tp 
SET		tp.civil_flag = 	CASE WHEN ISNULL(d.cnt_civil ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.cancellation_flag = 			CASE WHEN ISNULL(d.cnt_cancelled ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.bankruptcy_flag = 			CASE WHEN ISNULL(d.cnt_bankruptcy ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.insolvency_flag = 			CASE WHEN ISNULL(d.cnt_insolvency ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.criminal_flag = 			CASE WHEN ISNULL(d.cnt_criminal ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.other_flag = 			CASE WHEN ISNULL(d.cnt_other ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.influence_flag = 			CASE WHEN ISNULL(d.cnt_conviction ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.suspension_flag = 			CASE WHEN ISNULL(d.cnt_driverrestricted ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.driving_flag = 			CASE WHEN ISNULL(d.cnt_driving ,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.declineinsurance_flag = 			CASE WHEN ISNULL(d.cnt_insurance ,0) > 0 THEN 'Y' ELSE 'N' END ,

		tp.civil_cnt = ISNULL(d.cnt_civil ,0) ,
		tp.cancellation_cnt = 		ISNULL(d.cnt_cancelled ,0) ,
		tp.bankruptcy_cnt = 		ISNULL(d.cnt_bankruptcy ,0) ,
		tp.insolvency_cnt = 		ISNULL(d.cnt_insolvency ,0) ,
		tp.criminal_cnt = 		ISNULL(d.cnt_criminal ,0) ,
		tp.other_cnt = 		ISNULL(d.cnt_other ,0) ,
		tp.influence_cnt = 		ISNULL(d.cnt_conviction ,0) ,
		tp.suspension_cnt = 		ISNULL(d.cnt_driverrestricted ,0), 
		tp.driving_cnt = 		ISNULL(d.cnt_driving ,0) ,
		tp.declineinsurance_cnt = 		ISNULL(d.cnt_insurance ,0) ,

		tp.fileclaim_flag = CASE WHEN ISNULL(ci.fileclaim_cnt,0) > 0 THEN 'Y' ELSE 'N' END ,
		tp.fileclaim_cnt = ISNULL(ci.fileclaim_cnt,0),
		tp.fileclaim_amt = ISNULL(ci.fileclaim_amt,0),
		tp.fileclaim_cnt_12 = ISNULL(ci.fileclaim_cnt_12,0),
		tp.fileclaim_amt_12 = ISNULL(ci.fileclaim_amt_12,0),
		tp.fileclaim_cnt_36 = ISNULL(ci.fileclaim_cnt_36,0),
		tp.fileclaim_amt_36 = ISNULL(ci.fileclaim_amt_36,0),
		tp.fileclaim_cnt_nws = ISNULL(ci.fileclaim_cnt_nws,0),
		tp.fileclaim_amt_nws = ISNULL(ci.fileclaim_amt_nws,0),
		tp.fileclaim_cnt_12_nws = ISNULL(ci.fileclaim_cnt__12_nws,0),
		tp.fileclaim_amt_12_nws = ISNULL(ci.fileclaim_amt_12_nws,0),
		tp.fileclaim_cnt_36_nws = ISNULL(ci.fileclaim_cnt_36_nws,0),
		tp.fileclaim_amt_36_nws = ISNULL(ci.fileclaim_amt_36_nws,0),
		tp.declineclaim_amt = ISNULL(cd.declineclaim_amt,0) ,
		tp.declineclaim_cnt = ISNULL(cd.declineclaim_cnt,0) ,
		tp.declineclaim_flag = CASE WHEN cd.policycharacteristicslocator IS NOT NULL THEN 'Y' ELSE 'N' END


FROM	AW_SRC.socotra.transaction_policy tp
		LEFT JOIN declarations d ON d.policycharacteristicslocator = tp.policyCharacteristicsLocator 
		LEFT JOIN claim_incurred ci ON ci.policycharacteristicslocator = tp.policyCharacteristicsLocator 
		LEFT JOIN claim_decline cd ON cd.policycharacteristicslocator = tp.policyCharacteristicsLocator ;

--step 4 (update vehicle metrics)
;WITH vehicle AS (
SELECT	
        pc.policyCharacteristicsLocator,
		SUM(ex.attachment_type_cnt) AS attachment_type_cnt,
        SUM(ex.accessory_type_cnt) AS accessory_type_cnt,
		SUM(ex.modification_type_cnt) AS modification_type_cnt,
		SUM(ex.party_type_cnt) AS party_type_cnt,
		SUM(ex.youngdriver_dob_cnt) AS youngdriver_dob_cnt,
		SUM(ex.veh_purpose_cnt) AS veh_purpose_cnt
FROM 
(
SELECT	pvt_va.exposureCharacteristicsLocator,
		pvt_va.attachment_type_cnt,
		pvt_va.accessory_type_cnt,
		pvt_va.modification_type_cnt,
		pvt_va.youngdriver_dob_cnt,
		pvt_va.party_type_cnt,
		pvt_va.veh_purpose_cnt
from
(
SELECT	
		a.exposureCharacteristicsLocator,
		a.type,
		SUM(cnt) AS cnt
FROM 
		(
		SELECT exposurecharacteristicslocator,'accessory_type_cnt' AS type,COUNT(groupLocator) AS cnt FROM AW_SRC.socotra.vehicle_accessories_group WITH(NOLOCK) GROUP BY exposureCharacteristicsLocator
		UNION ALL
		SELECT exposurecharacteristicslocator,'attachment_type_cnt' AS type,COUNT(groupLocator) AS cnt FROM AW_SRC.socotra.vehicle_attachments_group WITH(NOLOCK) GROUP BY exposureCharacteristicsLocator
		UNION ALL
		SELECT exposurecharacteristicslocator,'modification_type_cnt' AS type,COUNT(groupLocator) AS cnt FROM AW_SRC.socotra.vehicle_modifications_group WITH(NOLOCK) GROUP BY exposureCharacteristicsLocator
		UNION ALL
		SELECT exposurecharacteristicslocator,'youngdriver_dob_cnt' AS type,COUNT(groupLocator) AS cnt FROM AW_SRC.socotra.vehicle_drivers_group WITH(NOLOCK) GROUP BY exposureCharacteristicsLocator
		UNION ALL
		SELECT exposurecharacteristicslocator,'party_type_cnt' AS type,COUNT(groupLocator) AS cnt FROM AW_SRC.socotra.vehicle_interested_parties_group WITH(NOLOCK) GROUP BY exposureCharacteristicsLocator
		UNION ALL
		SELECT exposurecharacteristicslocator,'veh_purpose_cnt' AS type,purpose_cnt AS cnt FROM AW_SRC.socotra.v_transaction_vehicle_purpose
		) a
GROUP BY
		a.exposureCharacteristicsLocator,
		a.type
) veh_att PIVOT (MAX(veh_att.cnt) FOR type IN ([accessory_type_cnt],[attachment_type_cnt],[modification_type_cnt],[youngdriver_dob_cnt],[party_type_cnt],[veh_purpose_cnt])) AS pvt_va
) ex
LEFT JOIN AW_SRC.socotra.exposureModifications em ON em.newExposureCharacteristicsLocator = ex.exposureCharacteristicsLocator
LEFT JOIN AW_SRC.socotra.Modifications m ON m.modificationLocator = em.policyModificationLocator
LEFT JOIN AW_SRC.socotra.policyCharacteristics pc ON pc.policyCharacteristicsLocator = m.newPolicyCharacteristicsLocator
INNER JOIN #policies_to_load pl ON pl.policy_locator = pc.policyLocator
GROUP BY
		pc.policyCharacteristicsLocator)

UPDATE	tp
SET		tp.veh_purpose_cnt = ISNULL(v.veh_purpose_cnt,0) ,
		tp.accessory_type_cnt = ISNULL(v.accessory_type_cnt,0),
		tp.attachment_type_cnt = ISNULL(v.attachment_type_cnt,0),
		tp.modification_type_cnt = ISNULL(v.modification_type_cnt,0),
		tp.youngdriver_dob_cnt = ISNULL(v.youngdriver_dob_cnt,0),
		tp.party_type_cnt = ISNULL(v.party_type_cnt,0),

		tp.policy_status =	CASE WHEN ps.bound_flag = 'Y' THEN CASE	WHEN tp.endorsement_name = 'modification.policy.create' THEN 'Bound'
																	WHEN tp.endorsement_name = 'change.general' THEN 'Endorsement'
																	WHEN tp.endorsement_name = 'modification.policy.withdraw' THEN 'Withdrawn'
																	WHEN tp.endorsement_name = 'modification.policy.cancel' THEN 'Cancelled'
																	ELSE 'Endorsement' END
								 ELSE CASE	WHEN ps.policy_status = 'accept' THEN 'Quote Accepted'
											WHEN ps.policy_status = 'reject' THEN 'Referral Declined'
											WHEN ps.policy_status = 'none' THEN 'Referral Required'
											WHEN ps.policy_status IS NULL THEN 'Referral InProgress' END
							END
FROM	AW_SRC.socotra.transaction_policy tp
		LEFT JOIN vehicle v ON v.policyCharacteristicsLocator = tp.policyCharacteristicsLocator 
		LEFT JOIN AW_SRC.socotra.v_policy_status ps ON ps.policy_id = tp.policy_id

--set endorsement enddates for withdrawn/cancelled policies
UPDATE	AW_SRC.socotra.transaction_policy
SET		endorsement_enddate = endorsement_startdate
WHERE	policy_status IN ('Withdrawn','Cancelled')
		AND endorsement_enddate = '9999-12-31';

		/*--remove dupes(if any) due to bad data
		SELECT policy_id INTO #dupes FROM AW_SRC.socotra.summary_policy WITH(NOLOCK) GROUP BY policy_id HAVING COUNT(*)>1 ;

		DELETE FROM AW_SRC.socotra.summary_policy WHERE policy_id IN (SELECT policy_id FROM #dupes);
		*/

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
