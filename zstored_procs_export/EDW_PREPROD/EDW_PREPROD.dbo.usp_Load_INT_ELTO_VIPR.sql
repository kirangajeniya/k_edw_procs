-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_INT_ELTO_VIPR


CREATE   PROCEDURE dbo.usp_Load_INT_ELTO_VIPR

As

TRUNCATE TABLE dbo.INT_ELTO_VIPR;

WITH NONVIPR AS (
            SELECT DISTINCT policyreference, policysource, Lead_Follow, Reinsurance FROM EDW_PREPROD.dbo.LKP_ELTO_GENIUS
							UNION
            SELECT DISTINCT policyreference, policysource, Lead_Follow, Reinsurance FROM EDW_PREPROD.dbo.LKP_ELTO_OB
							UNION
            SELECT DISTINCT Broker_Reference_Number AS policyreference, policysource, Lead_Follow, Reinsurance FROM EDW_PREPROD.dbo.LKP_ELTO_Websure
)

, VIPR AS (
            SELECT 
                CASE WHEN PolicyReference LIKE 'P%'
                AND PolicyReference NOT LIKE '%/%'
                    THEN SUBSTRING(PolicyReference, 1, 10)
                    ELSE PolicyReference
                END 
                  AS vipr_policyreference,
                PolicyReference AS vipr_orgpolicyreferce,
                *
            FROM 
                EDW_PREPROD.dbo.LKP_ELTO_VIPR -- elto_report
            WHERE 
                policysource = 20  -- VIPR
)

INSERT INTO dbo.INT_ELTO_VIPR
(
	[Current_InsurerID]
   ,[Original_Insurer ID]
   ,[PolicyReference]
   ,[org_PolicyReference]
   ,[org_broker_reference_number]
   ,[Broker_Reference_Number]
   ,[DummyPolicyFlag]
   ,[Cover_StartDate]
   ,[Cover_EndDate]
   ,[PolicyType]
   ,[PolicyHolderName]
   ,[EmployerName]
   ,[EffectiveDate]
   ,[SuppliedFullAddress]
   ,[ERNExemptFlag]
   ,[EmployerReferenceNumber]
   ,[TrailerRecordType]
   ,[policysource]
   ,[LineNumber]
   ,[LocationID]
)
SELECT DISTINCT
		CASE 
				WHEN nonvipr.policysource IN (2, 11)      THEN '0184'
				WHEN UPPER(nonvipr.policysource) IN (1)   THEN '0197'
				ELSE ''
		END 
			AS 'Current_InsurerID',
									
		CASE
				WHEN nonvipr.policysource IN (2, 11)      THEN '0184'
				WHEN UPPER(nonvipr.policysource) IN (1)   THEN '0197'
				ELSE ''
		END 
			AS 'Original_Insurer ID',
									
		--vipr.PolicyReference,
		vipr.vipr_policyreference      AS PolicyReference,
		vipr.vipr_orgpolicyreferce     AS org_PolicyReference,
		vipr.Broker_Reference_Number   AS org_broker_reference_number,
		-- nonvipr.Lead_Follow,
		-- nonvipr.Reinsurance,
		vipr.Broker_Reference_Number,
		'N'   AS 'DummyPolicyFlag',
		vipr.Cover_StartDate,
		vipr.Cover_EndDate,
		'P'   AS PolicyType,
		-- vipr.AssuredName AS 'PolicyHolderName',
								
		CASE WHEN vipr.AssuredName LIKE '%¡%' 
				THEN REPLACE(
						vipr.AssuredName,
						SUBSTRING(vipr.AssuredName, PATINDEX('%[^0-9A-Z .,-#&() ]%', vipr.AssuredName), 1),
						''
				)
				ELSE vipr.AssuredName
		END 
			AS PolicyHolderName,
									
		--vipr.AssuredName AS EmployerName,
		CASE WHEN vipr.AssuredName LIKE '%¡%' 
				THEN REPLACE(
						vipr.AssuredName,
						SUBSTRING(vipr.AssuredName, PATINDEX('%[^0-9A-Z .,-#&() ]%', vipr.AssuredName), 1),
						''
				)
				ELSE vipr.AssuredName
		END 
			AS EmployerName,
									
		'CCYYMMDD'                                           AS 'EffectiveDate',
		vipr.AssuredAddress                                  AS 'SuppliedFullAddress',
		-- '1'                                               AS 'SuppliedAddressType',
		vipr.Assured_ERNExempt                               AS 'ERNExemptFlag',
		CONVERT(VARCHAR(20), vipr.Assured_EmployeeNumber)    AS 'EmployerReferenceNumber',
		'T' 'TrailerRecordType',
		vipr.policysource,
		0 AS 'LineNumber',
		0 AS 'LocationID'
						
FROM 
		VIPR     vipr
								
				LEFT JOIN 
		NONVIPR     nonvipr
				ON vipr.vipr_policyreference = nonvipr.PolicyReference 
										
WHERE 
		--policysource = 'VIPR'  -- 20: Viper
		ISNULL(vipr.Attachment, 0) < 5000000
		AND vipr.Cover_StartDate < vipr.Cover_EndDate
		AND (ISNULL(vipr.Country,'') = '' OR vipr.Country = 'GB')
		AND LEN(ISNULL(vipr.Assured_EmployeeNumber, 0)) <= 20
		AND ISNULL(vipr.AssuredAddress, '') <> ''
		AND (
				nonvipr.Lead_Follow = 'Lead'
				OR ISNULL(nonvipr.Lead_Follow, '') = ''
		)
		AND (
				UPPER(nonvipr.Reinsurance) IN ('DIRECT', 'CASUALTY - DIRECT')
				OR ISNULL(nonvipr.Reinsurance, '') = ''
		)
		AND vipr.PolicyReference IS NOT NULL