
CREATE VIEW socotra.v_vehicle
AS 

WITH	

policies AS 
(
SELECT 	p.policyDisplayId AS policy_id,
		p.policyLocator
FROM	socotra.policyCharacteristics pc WITH(NOLOCK)
		INNER JOIN socotra.policies p WITH(NOLOCK) ON p.policyLocator = pc.policyLocator
WHERE	
		ISNULL(broker_account,'') != 'ALLIEDWBROK_PRDTEST'
),
	
Perilamounts AS 
		(
		SELECT	 a.PolicyLocator
				,a.ExposureLocator
				,SUM(a.premium) AS premium
				,SUM(a.technicalpremium) AS technicalpremium
				,SUM(a.deductible) AS deductible
		FROM 
		(SELECT	 pc.policyLocator
				,vc.exposureLocator
				,(CAST(pc.premium AS MONEY)) AS premium
				,(CAST(pc.technicalPremium AS MONEY)) AS technicalpremium
				,(CAST(0 AS MONEY)) AS deductible
				,RANK() OVER (PARTITION BY pc.policyLocator,vc.exposureLocator ORDER BY m.modificationNumber DESC) AS is_current
		FROM	
				socotra.perilCharacteristics pc
				LEFT JOIN socotra.exposureCharacteristics vc ON vc.exposureCharacteristicLocator = pc.exposureCharacteristicsLocator
				LEFT JOIN socotra.modifications m ON m.modificationLocator = pc.policyModificationLocator
		) a 
		WHERE a.is_current = 1
		GROUP BY
				a.PolicyLocator,
				a.ExposureLocator
		),

ExposureCharacteristics_latest	AS 
		(
		SELECT ec.exposureLocator,ec.exposureCharacteristicLocator
		FROM 
		(
		SELECT	exposureLocator,exposureCharacteristicLocator,startTimestamp,endTimestamp,replacedTimestamp,
				RANK() OVER(PARTITION BY exposureLocator ORDER BY startTimestamp DESC) AS is_current
		FROM	socotra.exposureCharacteristics
		WHERE	replacedTimestamp = '1900-01-01 00:00:00.000'
		) ec
		WHERE	ec.is_current = 1
		)

 
SELECT	
		DISTINCT --temporary fix
		 vp.policy_id AS policy_id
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
		,vp.vehicle_cnt as vehicle_cnt
		-- flags values
        ,CASE WHEN vc.vehicle_mechanical_q = 'Yes' THEN 'Y' ELSE 'N' END  AS mechanical_flag_1
        ,CASE WHEN vc.vehicle_registered_q = 'Yes' THEN 'Y' ELSE 'N' END AS registered_flag_1 
        ,CASE WHEN vc.vehicle_rust_q = 'Yes' THEN 'Y' ELSE 'N' END AS rust_flag_1
		,CASE WHEN vc.hirecar = 'Yes' THEN 'Y' ELSE 'N' END AS hirecar_flag_1
		,CASE WHEN vc.disability = 'Yes' THEN 'Y' ELSE 'N' END  AS disability_flag_1
		,e.createdTimestamp AS CreatedTimestamp
		,pa.premium AS commercial_premium_vehicle
		,pa.technicalpremium AS technical_premium_vehicle
		,pa.deductible
		--policy declaration attributes
		,vp.cancellation_flag
		,vp.bankruptcy_flag
		,vp.insolvency_flag
		,vp.criminal_flag
		,vp.civil_flag
		,vp.other_flag
		,vp.influence_flag
		,vp.suspension_flag
		,vp.driving_flag
		,vp.declineinsurance_flag
		,vp.cancellation_cnt
		,vp.bankruptcy_cnt
		,vp.insolvency_cnt
		,vp.criminal_cnt
		,vp.civil_cnt
		,vp.other_cnt
		,vp.influence_cnt
		,vp.suspension_cnt
		,vp.driving_cnt
		,vp.declineinsurance_cnt
		--claim attributes
		,vp.fileclaim_flag		
		,vp.fileclaim_cnt
		,vp.fileclaim_amt
		,vp.fileclaim_cnt_12
		,vp.fileclaim_amt_12
		,vp.fileclaim_cnt_36
		,vp.fileclaim_amt_36
		,vp.fileclaim_cnt_nws
		,vp.fileclaim_amt_nws
		,vp.fileclaim_cnt_12_nws
		,vp.fileclaim_amt_12_nws
		,vp.fileclaim_cnt_36_nws
		,vp.fileclaim_amt_36_nws
		,vp.declineclaim_flag
		,vp.declineclaim_cnt
		,vp.declineclaim_amt
		,vp.commercial_premium_policy AS commercial_premium_policy
		,vp.technical_premium_policy AS technical_premium_policy
		
		--vehicle attributes
		--vehicle accessory
		,ISNULL(veh_acc.accessory_type_cnt,0) AS accessory_type_cnt
		,CASE WHEN ISNULL(veh_acc.accessory_type_cnt,0) =0 THEN 'N' ELSE 'Y' END AS accessory_type_flag_1
		,veh_acc.accessory_type_1
		,veh_acc.accessory_type_2
		,veh_acc.accessory_type_3
		,veh_acc.accessory_type_4
		,veh_acc.accessory_type_5
		,veh_acc.accessory_type_6
		,veh_acc.accessory_type_7
		,veh_acc.accessory_type_8
		,veh_acc.accessory_type_9
		,veh_acc.accessory_type_10
		,veh_acc.accessory_type_11
		,veh_acc.accessory_type_12
		,veh_acc.accessory_type_13
		,veh_acc.accessory_type_14
		,veh_acc.accessory_type_15
		,veh_acc.accessory_type_16
		,veh_acc.accessory_type_17
		,veh_acc.accessory_si_1
		,veh_acc.accessory_si_2
		,veh_acc.accessory_si_3
		,veh_acc.accessory_si_4
		,veh_acc.accessory_si_5
		,veh_acc.accessory_si_6
		,veh_acc.accessory_si_7
		,veh_acc.accessory_si_8
		,veh_acc.accessory_si_9
		,veh_acc.accessory_si_10
		,veh_acc.accessory_si_11
		,veh_acc.accessory_si_12
		,veh_acc.accessory_si_13
		,veh_acc.accessory_si_14
		,veh_acc.accessory_si_15
		,veh_acc.accessory_si_16
		,veh_acc.accessory_si_17
		--vehicle modification
		,ISNULL(veh_mod.modification_type_cnt,0) AS modification_type_cnt
		,CASE WHEN ISNULL(veh_mod.modification_type_cnt,0)=0 THEN 'N' ELSE 'Y' END AS modification_type_flag_1
		,veh_mod.modification_type_1
		,veh_mod.modification_type_2
		,veh_mod.modification_type_3
		,veh_mod.modification_type_4
		,veh_mod.modification_type_5
		,veh_mod.modification_type_6
		,veh_mod.modification_type_7
		,veh_mod.modification_type_8
		,veh_mod.modification_type_9
		,veh_mod.modification_type_10
		,veh_mod.modification_type_11
		,veh_mod.modification_type_12
		,veh_mod.modification_type_13
		,veh_mod.modification_type_14
		,veh_mod.modification_type_15
		,veh_mod.modification_type_16
		,veh_mod.modification_type_17
		,veh_mod.modification_si_1
		,veh_mod.modification_si_2
		,veh_mod.modification_si_3
		,veh_mod.modification_si_4
		,veh_mod.modification_si_5
		,veh_mod.modification_si_6
		,veh_mod.modification_si_7
		,veh_mod.modification_si_8
		,veh_mod.modification_si_9
		,veh_mod.modification_si_10
		,veh_mod.modification_si_11
		,veh_mod.modification_si_12
		,veh_mod.modification_si_13
		,veh_mod.modification_si_14
		,veh_mod.modification_si_15
		,veh_mod.modification_si_16
		,veh_mod.modification_si_17
		--vehicle attachment
		,ISNULL(veh_att.attachment_type_cnt,0) AS attachment_type_cnt
		,CASE WHEN ISNULL(veh_att.attachment_type_cnt,0)=0 THEN 'N' ELSE 'Y' END AS attachment_type_flag_1
		,veh_att.attachment_type_1
		,veh_att.attachment_type_2
		,veh_att.attachment_type_3
		,veh_att.attachment_type_4
		,veh_att.attachment_type_5
		,veh_att.attachment_type_6
		,veh_att.attachment_type_7
		,veh_att.attachment_type_8
		,veh_att.attachment_type_9
		,veh_att.attachment_type_10
		,veh_att.attachment_type_11
		,veh_att.attachment_type_12
		,veh_att.attachment_type_13
		,veh_att.attachment_type_14
		,veh_att.attachment_type_15
		,veh_att.attachment_type_16
		,veh_att.attachment_type_17
		,veh_att.attachment_si_1
		,veh_att.attachment_si_2
		,veh_att.attachment_si_3
		,veh_att.attachment_si_4
		,veh_att.attachment_si_5
		,veh_att.attachment_si_6
		,veh_att.attachment_si_7
		,veh_att.attachment_si_8
		,veh_att.attachment_si_9
		,veh_att.attachment_si_10
		,veh_att.attachment_si_11
		,veh_att.attachment_si_12
		,veh_att.attachment_si_13
		,veh_att.attachment_si_14
		,veh_att.attachment_si_15
		,veh_att.attachment_si_16
		,veh_att.attachment_si_17
		--vehicle young driver
		,ISNULL(veh_you.youngdriver_cnt,0) AS youngdriver_DOB_cnt
		,CASE WHEN ISNULL(veh_you.youngdriver_cnt,0)=0 THEN 'N' ELSE 'Y' END AS youngdriver_DOB_flag_1
		,veh_you.youngdriver_DOB_1
		,veh_you.youngdriver_DOB_2
		,veh_you.youngdriver_DOB_3
		,veh_you.youngdriver_DOB_4
		,veh_you.youngdriver_DOB_5
		,veh_you.youngdriver_DOB_6
		,veh_you.youngdriver_DOB_7
		,veh_you.youngdriver_DOB_8
		,veh_you.youngdriver_DOB_9
		,veh_you.youngdriver_DOB_10
		,veh_you.youngdriver_DOB_11
		,veh_you.youngdriver_DOB_12
		,veh_you.youngdriver_DOB_13
		,veh_you.youngdriver_DOB_14
		,veh_you.youngdriver_DOB_15
		,veh_you.youngdriver_DOB_16
		,veh_you.youngdriver_DOB_17
		,veh_you.youngdriver_AgeObtain_1
		,veh_you.youngdriver_AgeObtain_2
		,veh_you.youngdriver_AgeObtain_3
		,veh_you.youngdriver_AgeObtain_4
		,veh_you.youngdriver_AgeObtain_5
		,veh_you.youngdriver_AgeObtain_6
		,veh_you.youngdriver_AgeObtain_7
		,veh_you.youngdriver_AgeObtain_8
		,veh_you.youngdriver_AgeObtain_9
		,veh_you.youngdriver_AgeObtain_10
		,veh_you.youngdriver_AgeObtain_11
		,veh_you.youngdriver_AgeObtain_12
		,veh_you.youngdriver_AgeObtain_13
		,veh_you.youngdriver_AgeObtain_14
		,veh_you.youngdriver_AgeObtain_15
		,veh_you.youngdriver_AgeObtain_16
		,veh_you.youngdriver_AgeObtain_17
		--vehicle interested party
		,ISNULL(veh_par.party_type_cnt,0) AS party_type_cnt
		,CASE WHEN ISNULL(veh_par.party_type_cnt,0)=0 THEN 'N' ELSE 'Y' END AS party_type_flag_1
		,veh_par.party_type_1
		,veh_par.party_type_2
		,veh_par.party_type_3
		,veh_par.party_type_4
		,veh_par.party_type_5
		,veh_par.party_type_6
		,veh_par.party_type_7
		,veh_par.party_type_8
		,veh_par.party_type_9
		,veh_par.party_type_10
		,veh_par.party_type_11
		,veh_par.party_type_12
		,veh_par.party_type_13
		,veh_par.party_type_14
		,veh_par.party_type_15
		,veh_par.party_type_16
		,veh_par.party_type_17
		--vehicle purpose
		,ISNULL(veh_pur.purpose_cnt,0) AS veh_purpose_cnt
		,veh_pur.Purpose_1 AS veh_Purpose_1
		,veh_pur.Purpose_2 AS veh_Purpose_2
		,veh_pur.Purpose_3 AS veh_Purpose_3
		,veh_pur.Purpose_4 AS veh_Purpose_4
		,veh_pur.Purpose_5 AS veh_Purpose_5
		,veh_pur.Purpose_6 AS veh_Purpose_6
		,veh_pur.Purpose_7 AS veh_Purpose_7
		,veh_pur.Purpose_8 AS veh_Purpose_8
		,veh_pur.Purpose_9 AS veh_Purpose_9
		,veh_pur.Purpose_10 AS veh_Purpose_10
		,veh_pur.Purpose_11 AS veh_Purpose_11
		,veh_pur.Purpose_12 AS veh_Purpose_12
		,veh_pur.Purpose_13 AS veh_Purpose_13
		,veh_pur.Purpose_14 AS veh_Purpose_14
		,veh_pur.Purpose_15 AS veh_Purpose_15
		,veh_pur.Purpose_15 AS veh_Purpose_16
		,veh_pur.Purpose_15 AS veh_Purpose_17
		--policy status
		,vp.bound_flag
		,vp.quote_flag
		,vp.declined_flag
		,vp.referral_flag
		,ISNULL(veh_acc.accessory_si_total,0) AS accessory_si
		,ISNULL(veh_mod.modification_si_total,0) AS modification_si
		,ISNULL(veh_att.attachment_si_total,0) AS attachments_si
FROM	
		socotra.exposures e
		LEFT JOIN policies p ON p.policyLocator = e.policyLocator
		LEFT JOIN exposurecharacteristics_latest ecl ON ecl.exposurelocator = e.exposurelocator
		LEFT JOIN socotra.exposureCharacteristics vc ON vc.exposureLocator = ecl.exposurelocator AND vc.exposureCharacteristicLocator = ecl.exposureCharacteristicLocator
		LEFT JOIN Perilamounts pa ON pa.PolicyLocator = e.policyLocator	AND pa.ExposureLocator = e.exposureLocator
		LEFT JOIN socotra.v_summary_vehicle_accessories veh_acc ON veh_acc.vehicle_id = e.vehicleid
		LEFT JOIN socotra.v_summary_vehicle_modifications veh_mod ON veh_mod.vehicle_id = e.vehicleid
		LEFT JOIN socotra.v_summary_vehicle_attachments veh_att ON veh_att.vehicle_id = e.vehicleid
		LEFT JOIN socotra.v_summary_vehicle_youngdriver veh_you ON veh_you.vehicle_id = e.vehicleid 
		LEFT JOIN socotra.v_summary_vehicle_party veh_par ON veh_par.vehicle_id = e.vehicleid
		LEFT JOIN socotra.v_summary_vehicle_purpose veh_pur ON veh_pur.vehicle_id = e.vehicleid 
		LEFT JOIN socotra.v_policy vp ON vp.policy_id = p.policy_id


