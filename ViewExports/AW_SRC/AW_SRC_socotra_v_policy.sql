
CREATE VIEW socotra.v_policy
AS 

WITH
PolicyCharacteristics_latest 
AS	(
					SELECT	pc.policylocator,
							pc.policyCharacteristicsLocator
					FROM	
					(
					SELECT	policyLocator,policyCharacteristicsLocator,startTimestamp,endTimestamp,replacedTimestamp,
							RANK() OVER(PARTITION BY policyLocator ORDER BY startTimestamp DESC) AS is_current
					FROM	socotra.policyCharacteristics
					WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
							AND ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST'
					) pc	
					WHERE	pc.is_current=1
	),

policy_vehicle
AS	(
			SELECT	e.PolicyLocator AS policy_id,
					SUM(veh_pur.purpose_cnt) AS veh_purpose_cnt,
					SUM(veh_acc.accessory_type_cnt) AS accessory_type_cnt,
					SUM(veh_mod.modification_type_cnt) AS modification_type_cnt,
					SUM(veh_att.attachment_type_cnt) AS attachment_type_cnt,
					SUM(veh_you.youngdriver_cnt) AS youngdriver_yob_cnt,
					SUM(veh_par.party_type_cnt) AS party_type_cnt
			FROM	socotra.exposures e
					LEFT JOIN socotra.v_summary_vehicle_purpose veh_pur ON e.vehicleId = veh_pur.vehicle_id
					LEFT JOIN socotra.v_summary_vehicle_accessories veh_acc ON e.vehicleid = veh_acc.vehicle_id
					LEFT JOIN socotra.v_summary_vehicle_modifications veh_mod ON e.vehicleid = veh_mod.vehicle_id
					LEFT JOIN socotra.v_summary_vehicle_attachments veh_att ON e.vehicleid = veh_att.vehicle_id
					LEFT JOIN socotra.v_summary_vehicle_youngdriver veh_you ON e.vehicleid = veh_you.vehicle_id
					LEFT JOIN socotra.v_summary_vehicle_party veh_par ON e.vehicleid = veh_par.vehicle_id
			GROUP BY e.PolicyLocator
	) ,

claim
AS (
SELECT 
		c.PolicyLocator AS policyid , 
		COUNT(c.groupLocator) AS fileclaim_cnt,
        SUM(CAST(c.claim_amount AS MONEY)) AS fileclaim_amt,

        SUM(CASE WHEN DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=12 THEN 1 ELSE 0 END)  AS fileclaim_cnt_12,
		SUM(CASE WHEN DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=12 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS fileclaim_amt_12,

        SUM(CASE WHEN DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=36 THEN 1 ELSE 0 END)  AS fileclaim_cnt_36,
		SUM(CASE WHEN DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=36 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS fileclaim_amt_36,

		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN 1 ELSE 0 END) AS 	fileclaim_cnt_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_nws ,
		
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=12 THEN 1 ELSE 0 END) AS 	fileclaim_cnt__12_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=12 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_12_nws ,
		
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=36 THEN 1 ELSE 0 END) AS 	fileclaim_cnt_36_nws ,
		SUM(CASE WHEN c.claim_fault IN ('Dual Liability','Natural Hazard (eg fire, flood, hail)', 'Insured At Fault') 
					  AND DATEDIFF(MM,c.claim_loss_date,originalContractStartTimestamp) <=36 THEN CAST(c.claim_amount AS MONEY) ELSE 0 END) AS 	fileclaim_amt_36_nws
FROM	
		(
		SELECT 
				pc.PolicyLocator ,
				pc.policyCharacteristicsLocator, 
				p.originalContractStartTimestamp ,
				c.claim_amount,
				c.claim_loss_date,
				c.claim_fault,
				c.grouplocator,
				RANK() OVER(PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
		FROM	socotra.claims_incurred_group c WITH(NOLOCK)
				INNER JOIN socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyCharacteristicsLocator = c.policyCharacteristicsLocator
				INNER JOIN socotra.policies p WITH(NOLOCK) ON p.policylocator = pc.policyLocator
		WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
				AND ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST'
		) AS c
WHERE	c.is_current = 1
GROUP BY	
		c.policyLocator
	) ,

claim_decline
AS (
		SELECT 
				c.PolicyLocator AS policyid ,
				'Y' AS declineclaim_flag ,
				COUNT(c.groupLocator) AS declineclaim_cnt ,
				SUM(CAST(c.claim_declined_amount AS MONEY)) AS declineclaim_amt
		FROM	
				(
				SELECT 
						pc.PolicyLocator ,
						c.claim_declined_amount,
						c.grouplocator,
						RANK() OVER(PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
				FROM	socotra.claims_declined_group c WITH(NOLOCK)
						INNER JOIN socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyCharacteristicsLocator = c.policyCharacteristicsLocator
						INNER JOIN socotra.policies p WITH(NOLOCK) ON p.policylocator = pc.policyLocator
				WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
						AND ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST'
				) AS c
		WHERE	c.is_current = 1
		GROUP BY
				c.policyLocator
	) ,

policy_decl
AS (
SELECT
		 pivot_decl.policyid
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
SELECT	 decl_m.policyLocator AS policyid
		,decl_m.decl_type
		,COUNT(decl_m.Id) AS decl_cnt
FROM	
(SELECT	pc.policyLocator,
		decl.decl_type,
		decl.Id,
		RANK() OVER (PARTITION BY pc.policyLocator ORDER BY pc.startTimestamp DESC) AS is_current
FROM	
		socotra.policyCharacteristics pc WITH(NOLOCK)
		LEFT JOIN (	SELECT groupLocator AS Id,'civil' AS decl_type,policyCharacteristicsLocator FROM socotra.civil_group WITH(NOLOCK)
					UNION ALL
					SELECT groupLocator AS Id,'cancelled' AS decl_type,policyCharacteristicsLocator  FROM socotra.imposed_group WITH(NOLOCK)
					UNION ALL
					SELECT groupLocator AS Id,'bankrupt' AS decl_type,policyCharacteristicsLocator  FROM socotra.bankrupt_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'insolvent' AS decl_type,policyCharacteristicsLocator  FROM socotra.insolvent_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'criminal' AS decl_type,policyCharacteristicsLocator  FROM socotra.criminal_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'other' AS decl_type,policyCharacteristicsLocator  FROM socotra.other_disclosure_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'conviction' AS decl_type,policyCharacteristicsLocator  FROM socotra.driver_alcohol_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'driverrestricted' AS decl_type,policyCharacteristicsLocator  FROM socotra.driver_restricted_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'driving' AS decl_type,policyCharacteristicsLocator  FROM socotra.driver_traffic_group WITH(NOLOCK)
					UNION ALL 
					SELECT groupLocator AS Id,'insurance' AS decl_type,policyCharacteristicsLocator  FROM socotra.driver_refused_group WITH(NOLOCK)
				) decl ON decl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
WHERE	pc.replacedTimestamp = '1900-01-01 00:00:00.000'
		AND ISNULL(pc.broker_account,'') != 'ALLIEDWBROK_PRDTEST'
) decl_m
WHERE	decl_m.is_current = 1
GROUP BY	
		decl_m.policyLocator,
		decl_m.decl_type
		
) AS decl_list PIVOT (MAX(decl_list.decl_cnt) FOR decl_type IN ([civil],[cancelled],[bankrupt],[insolvent],[criminal],[other],[conviction],[driverrestricted],[driving],[insurance]) ) AS pivot_decl
)

SELECT	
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
		'' AS policyfees_currency,-- is missing
		CAST(pc.num_vehicles AS INT) AS vehicle_cnt,
        pst.policy_status AS policy_status , -- is missing

		--policy declaration & metrics
		CASE WHEN ISNULL(pd.cnt_cancelled,0) = 0 THEN 'N' ELSE 'Y' END AS cancellation_flag ,
		CASE WHEN ISNULL(pd.cnt_bankruptcy,0) = 0 THEN 'N' ELSE 'Y' END AS bankruptcy_flag ,
		CASE WHEN ISNULL(pd.cnt_insolvency,0) = 0 THEN 'N' ELSE 'Y' END AS insolvency_flag ,
		CASE WHEN ISNULL(pd.cnt_criminal,0) = 0 THEN 'N' ELSE 'Y' END AS criminal_flag ,
		CASE WHEN ISNULL(pd.cnt_civil,0) = 0 THEN 'N' ELSE 'Y' END AS civil_flag ,
		CASE WHEN ISNULL(pd.cnt_other,0) = 0 THEN 'N' ELSE 'Y' END AS other_flag ,
		CASE WHEN ISNULL(pd.cnt_conviction,0) = 0 THEN 'N' ELSE 'Y' END AS influence_flag ,
		CASE WHEN ISNULL(pd.cnt_driverrestricted,0) = 0 THEN 'N' ELSE 'Y' END AS suspension_flag ,
		CASE WHEN ISNULL(pd.cnt_driving,0) = 0 THEN 'N' ELSE 'Y' END AS driving_flag,
		CASE WHEN ISNULL(pd.cnt_insurance,0) = 0 THEN 'N' ELSE 'Y' END AS declineinsurance_flag,
        ISNULL(pd.cnt_civil ,0) AS civil_cnt,
        ISNULL(pd.cnt_cancelled ,0) AS cancellation_cnt,
        ISNULL(pd.cnt_bankruptcy ,0) AS bankruptcy_cnt,
        ISNULL(pd.cnt_insolvency ,0) AS insolvency_cnt,
        ISNULL(pd.cnt_criminal ,0) AS criminal_cnt,
        ISNULL(pd.cnt_other ,0) AS other_cnt,
        ISNULL(pd.cnt_conviction ,0) AS influence_cnt,
        ISNULL(pd.cnt_driverrestricted ,0) AS suspension_cnt,
        ISNULL(pd.cnt_driving ,0) AS driving_cnt,
        ISNULL(pd.cnt_insurance ,0) AS declineinsurance_cnt,
		
        CAST(ISNULL(ps.commercial_premium,0) AS MONEY) AS commercial_premium_policy,
        CAST(ISNULL(ps.technical_premium,0) AS MONEY) AS technical_premium_policy,
		pc.grossPremiumCurrency AS premium_currency,

		--claim metrics
		CASE WHEN ISNULL(c.fileclaim_cnt,0) > 0 THEN 'Y' ELSE 'N' END AS fileclaim_flag,
        ISNULL(c.fileclaim_cnt,0) AS fileclaim_cnt,
        ISNULL(c.fileclaim_amt,0) AS fileclaim_amt,
        ISNULL(c.fileclaim_cnt_12,0) AS fileclaim_cnt_12,
        ISNULL(c.fileclaim_amt_12,0) AS fileclaim_amt_12,
        ISNULL(c.fileclaim_cnt_36,0) AS fileclaim_cnt_36,
        ISNULL(c.fileclaim_amt_36,0) AS fileclaim_amt_36,
        ISNULL(c.fileclaim_cnt_nws,0) AS fileclaim_cnt_nws,
        ISNULL(c.fileclaim_amt_nws,0) AS fileclaim_amt_nws,
        ISNULL(c.fileclaim_cnt__12_nws,0) AS fileclaim_cnt_12_nws,
        ISNULL(c.fileclaim_amt_12_nws,0) AS fileclaim_amt_12_nws,
        ISNULL(c.fileclaim_cnt_36_nws,0) AS fileclaim_cnt_36_nws,
        ISNULL(c.fileclaim_amt_36_nws,0) AS fileclaim_amt_36_nws,
		
		ISNULL(cd.declineclaim_flag,'N') AS declineclaim_flag,
        ISNULL(cd.declineclaim_cnt,0) AS declineclaim_cnt,
        ISNULL(cd.declineclaim_amt,0) AS declineclaim_amt,
		--vehicle metrics
		ISNULL(veh.veh_purpose_cnt,0) AS veh_purpose_cnt,
		ISNULL(veh.accessory_type_cnt,0) AS accessory_type_cnt,
		ISNULL(veh.modification_type_cnt,0) AS modification_type_cnt,
		ISNULL(veh.attachment_type_cnt,0) AS attachment_type_cnt,
		ISNULL(veh.youngdriver_yob_cnt,0) AS youngdriver_dob_cnt,
		ISNULL(veh.party_type_cnt,0) AS party_type_cnt,
		pst.bound_flag,
		pst.quote_flag,
		pst.declined_flag,
		pst.referral_flag
FROM	
		PolicyCharacteristics_latest pcl
		LEFT JOIN socotra.policyCharacteristics pc WITH(NOLOCK) ON pc.policyLocator = pcl.policyLocator AND pcl.policyCharacteristicsLocator = pc.policyCharacteristicsLocator
		LEFT JOIN policy_decl pd ON pd.policyid = pc.policyLocator
		LEFT JOIN socotra.v_summary_policy ps ON ps.policylocator = pc.policyLocator
		LEFT JOIN claim c ON c.policyid = pc.policyLocator
		LEFT JOIN claim_decline cd ON cd.policyid = pc.policyLocator
		LEFT JOIN policy_vehicle veh ON veh.policy_id = pc.policyLocator
		LEFT JOIN socotra.Occupation o WITH(NOLOCK) ON o.OccupationName = pc.occupation
		LEFT JOIN socotra.policies p WITH(NOLOCK) ON p.policylocator = pc.policyLocator
		LEFT JOIN socotra.v_policy_status pst WITH(NOLOCK) ON pst.policy_id = p.policyDisplayId


