-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_INT_ELTO_OpenBox


CREATE   PROCEDURE dbo.usp_Load_INT_ELTO_OpenBox

As

TRUNCATE TABLE dbo.INT_ELTO_OpenBox;

WITH Q_OpenBox_w_Subsidiary AS (
								SELECT 
										PolicyReference,
										Broker_Reference_Number,
										Cover_StartDate,
										Cover_EndDate,
										'P'           AS PolicyType,
										AssuredName   AS 'PolicyHolderName',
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
										CASE WHEN PolicyType = 'P' THEN 0 ELSE 1 END  AS 'LineNumber',
										0 AS 'LocationID'
										
								FROM 
										EDW_PREPROD.dbo.LKP_ELTO_OB -- elto_report
								WHERE 
										policysource = 1  -- OpenBox
										AND LOB = 'W3'
										AND UPPER(AgreementType) IN ('OPEN MARKET', 'DECLARATION - DEC SIGNING', 'DECLARATION - MASTER EARNING')
										AND Attachment < 5000000
										AND Lead_Follow = 'Lead'
										AND UPPER(Reinsurance) = 'CASUALTY - DIRECT'
										AND UPPER(country) = 'UNITED KINGDOM'
										AND status IN ('Endorsed', 'Written', 'Cancelled')
										AND (
												CancellationDate IS NULL
												OR CancellationDate > Cover_StartDate
										)
)

, Q_OpenBox_no_Subsidiary AS (
								SELECT 
										PolicyReference,
										Broker_Reference_Number,
										Cover_StartDate,
										Cover_EndDate,
										'C'                          AS PolicyType,
										''                           AS 'Policy Holder Name',
										SubsidiaryName               AS 'EmployerName',
										SubsidiaryAddress            AS 'SuppliedFullAddress',
										Subsidiary_ERNExempt         AS 'ERNExemptFlag',
										Subsidiary_EmployeeNumber    AS 'EmployerReferenceNumber',
										policysource,
										CASE WHEN PolicyType = 'P' THEN 0 ELSE 1 END  AS 'LineNumber',
										0 AS 'LocationID'
										
								FROM 
										EDW_PREPROD.dbo.LKP_ELTO_OB -- elto_report
										
								WHERE 
										ISNULL(SubsidiaryName,'') <> ''
										AND policysource = 1  -- OpenBox
										AND LOB = 'W3'
										AND UPPER(AgreementType) IN ( 'OPEN MARKET', 'DECLARATION - DEC SIGNING', 'DECLARATION - MASTER EARNING' )
										AND Attachment < 5000000
										AND Lead_Follow = 'Lead'
										AND UPPER(Reinsurance) = 'CASUALTY - DIRECT'
										AND UPPER(country) = 'UNITED KINGDOM'
										AND status IN ('Endorsed', 'Written', 'Cancelled')
										AND (
												CancellationDate IS NULL
												OR CancellationDate > Cover_StartDate
										)
)

INSERT INTO dbo.INT_ELTO_OpenBox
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
		'0197' AS 'Current_InsurerID',
		'0197' AS 'Original_Insurer ID',
		SUBSTRING(PolicyReference, 1, 7)   AS PolicyReference,
		ob.PolicyReference                  AS org_PolicyReference,
		ob.Broker_Reference_Number          AS org_broker_reference_number,
		Broker_Reference_Number,
		'N'                                AS 'DummyPolicyFlag',
		Cover_StartDate,
		Cover_EndDate,
		PolicyType,
		CASE WHEN PolicyHolderName  LIKE '%¡%' 
				THEN REPLACE(
						PolicyHolderName,
						SUBSTRING(PolicyHolderName, PATINDEX('%[^0-9A-Z .,-#&() ]%', PolicyHolderName), 1),
						''
				)
				ELSE PolicyHolderName
		END 
			AS PolicyHolderName,
									
		CASE WHEN EmployerName LIKE '%¡%' 
				THEN REPLACE(
						EmployerName, 
						SUBSTRING(EmployerName, PATINDEX('%[^0-9A-Z .,-#&() ]%', EmployerName), 1), 
						''
				)
				ELSE EmployerName
		END 
			AS EmployerName,
									
		-- PolicyHolderName,
		-- ob.EmployerName,
		'CCYYMMDD' AS 'EffectiveDate',
		SuppliedFullAddress,
		-- '1' 'SuppliedAddressType',
								
		CASE WHEN ERNExemptFlag = 'No' THEN 'N' WHEN ob.ERNExemptFlag = 'Yes' THEN 'Y' ELSE '' END AS ERNExemptFlag,
		CONVERT(VARCHAR(20), EmployerReferenceNumber) AS EmployerReferenceNumber,
		'T' AS 'TrailerRecordType',
		policysource,
		ob.LineNumber,
		ob.LocationID
								
FROM (

		SELECT *
		FROM Q_OpenBox_w_Subsidiary
										
	UNION 
							
		SELECT *
		FROM Q_OpenBox_no_Subsidiary
) ob
WHERE 
		Cover_StartDate < ob.Cover_EndDate
		AND LEN(ISNULL(EmployerReferenceNumber, 0)) <= 20