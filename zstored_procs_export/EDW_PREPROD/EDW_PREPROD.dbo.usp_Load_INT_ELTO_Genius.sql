-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_INT_ELTO_Genius


CREATE   PROCEDURE dbo.usp_Load_INT_ELTO_Genius

As

TRUNCATE TABLE dbo.INT_ELTO_Genius;

WITH Q_GENIUS_w_Subsidiary AS (
								SELECT 
										PolicyReference,
										Broker_Reference_Number,
										Cover_StartDate,
										Cover_EndDate,
										'P' AS PolicyType,
										AssuredName AS 'PolicyHolderName',
										CASE WHEN SubsidiaryName IS NULL 
												THEN SubsidiaryName
												ELSE AssuredName
										END 
											AS 'EmployerName',
										
										CASE WHEN SubsidiaryAddress IS NULL 
												THEN SubsidiaryAddress
												ELSE AssuredAddress
										END 
											AS 'SuppliedFullAddress',
											
										Assured_ERNExempt        AS 'ERNExemptFlag',
										Assured_EmployeeNumber   AS 'EmployerReferenceNumber',
										policysource,
										CASE WHEN PolicyType = 'P' THEN 0 ELSE 1 END AS 'LineNumber',
										0 AS 'LocationID'

								FROM 
										EDW_PREPROD.dbo.LKP_ELTO_Genius -- elto_report
										
								WHERE 
										policysource = 2    -- GENIUS
										AND LOB = 'UK EL'
										AND UPPER(AgreementType) IN ('OPEN MARKET', 'DECLARATION - DEC SIGNING')
										AND Attachment < 5000000
										AND Lead_Follow = 'Lead'
										AND Reinsurance = 'Direct'
										AND UPPER(TRIM(country)) IN ('UK')  -- AND (ISNULL(country,'' )= '' OR UPPER(country) = 'UNITED KINGDOM')
										AND status IN ('Policy Booked', 'Policy Cancelled', 'Policy Expired', 'Policy Renewed')
)

, Q_GENIUS_no_Subsidiary AS (								
								SELECT 
										PolicyReference,
										Broker_Reference_Number,
										Cover_StartDate,
										Cover_EndDate,
										PolicyType,
										''                         AS 'Policy Holder Name',
										SubsidiaryName             AS 'EmployerName',
										SubsidiaryAddress          AS 'SuppliedFullAddress',
										Subsidiary_ERNExempt       AS 'ERNExemptFlag',
										Subsidiary_EmployeeNumber  AS 'EmployerReferenceNumber',
										policysource,
										CASE WHEN PolicyType = 'P' THEN 0 ELSE 1 END AS 'LineNumber',
										0 AS 'LocationID'

								FROM 
										EDW_PREPROD.dbo.LKP_ELTO_Genius -- elto_report
								
								WHERE 
										ISNULL(SubsidiaryName,'') <> ''
										AND policysource = 2  -- GENIUS
										AND LOB = 'UK EL'
										AND UPPER(AgreementType) IN ('OPEN MARKET', 'DECLARATION - DEC SIGNING')
										AND Attachment < 5000000
										AND Lead_Follow = 'Lead'
										AND Reinsurance = 'Direct'
										AND UPPER(TRIM(country)) IN ('UK')     --AND (ISNULL(country,'' )= '' OR UPPER(country) = 'UNITED KINGDOM')
										AND status IN ('Policy Booked', 'Policy Cancelled', 'Policy Expired', 'Policy Renewed')
)

INSERT INTO dbo.INT_ELTO_Genius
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
		'0184' AS 'Current_InsurerID',
		'0184' AS 'Original_Insurer ID',
								
		SUBSTRING(PolicyReference, 1, 7)  AS PolicyReference,
		g.PolicyReference                 AS org_PolicyReference,
		g.Broker_Reference_Number         AS org_broker_reference_number,
		CASE WHEN ISNULL(Broker_Reference_Number, '') = '' 
				THEN g.PolicyReference 
				ELSE g.Broker_Reference_Number 
		END 
			AS Broker_Reference_Number,
								
		'N' AS 'DummyPolicyFlag',
		Cover_StartDate,
		Cover_EndDate,
		PolicyType,
		CASE WHEN PolicyHolderName LIKE '%¡%' 
				THEN REPLACE(
						PolicyHolderName,
						SUBSTRING(PolicyHolderName, PATINDEX('%[^0-9A-Z .,-#&() ]%', PolicyHolderName), 1),
						''
				)
				ELSE
						PolicyHolderName
		END 
			AS PolicyHolderName,
									
		-- CASE
		--    WHEN EmployerName NOT LIKE '%’%' THEN
		--        REPLACE(EmployerName, SUBSTRING(EmployerName, PATINDEX('%[^0-9A-Z .,-#&() ]%', EmployerName), 1), '')
		--    ELSE
		--        EmployerName
		-- END AS EmployerName,
		-- PolicyHolderName,
								
		CASE WHEN ISNULL(EmployerName, '') = '' 
				THEN g.PolicyHolderName
				ELSE g.EmployerName
		END 
			AS EmployerName,
									
		'CCYYMMDD' AS 'EffectiveDate',
		SuppliedFullAddress,
		--  '1' 'SuppliedAddressType',
								
		CASE 
				WHEN ERNExemptFlag = 'No'    THEN 'N'
				WHEN g.ERNExemptFlag = 'Yes' THEN 'Y'
				ELSE ''
		END 
			AS ERNExemptFlag,
									
		CONVERT(VARCHAR(20), EmployerReferenceNumber) AS EmployerReferenceNumber,
		'T' 'TrailerRecordType',
		policysource,
		g.LineNumber,
		g.LocationID
									 
									 
									 
FROM (
		SELECT *
		FROM Q_GENIUS_w_Subsidiary

UNION 
								
		SELECT *
		FROM Q_GENIUS_no_Subsidiary

) g
WHERE 
		Cover_StartDate < g.Cover_EndDate
		AND LEN(ISNULL(EmployerReferenceNumber,0)) <= 20