-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_INT_ELTO_Websure


CREATE   PROCEDURE dbo.usp_Load_INT_ELTO_Websure

As

TRUNCATE TABLE dbo.INT_ELTO_Websure;

INSERT INTO dbo.INT_ELTO_Websure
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
		--PolicyReference,
		PolicyReference,
		PolicyReference AS org_PolicyReference,
		Broker_Reference_Number   AS org_broker_reference_number,
		Broker_Reference_Number   AS Broker_Reference_Number,
		'N'                       AS 'DummyPolicyFlag',
		Cover_StartDate,
		Cover_EndDate,
		PolicyType,
		CASE WHEN PolicyHolderName LIKE '%¡%' 
				THEN REPLACE(
						PolicyHolderName,
						SUBSTRING(PolicyHolderName, PATINDEX('%[^0-9A-Z .,-#&() ]%', PolicyHolderName), 1),
						''
				)
				ELSE PolicyHolderName
		END 
			AS 'PolicyHolderName',
									
		CASE WHEN EmployerName LIKE '%¡%' 
				THEN REPLACE(
						EmployerName, 
						SUBSTRING(EmployerName, PATINDEX('%[^0-9A-Z .,-#&() ]%', EmployerName), 1), 
						''
				)
				ELSE EmployerName
		END 
			AS 'EmployerName',
									
		'CCYYMMDD' AS 'EffectiveDate',
		SuppliedFullAddress,
		--SuppliedAddressType,
		ERNExemptFlag,
		EmployerReferenceNumber,
		TrailerRecordType,
		policysource,
		LineNumber,
		LocationID
								
FROM
(
		SELECT 
				'0184' AS 'Current_InsurerID',
				'0184' AS 'Original_Insurer ID',
				--PolicyReference,
				PolicyReference,
				Broker_Reference_Number,
				'N' AS 'DummyPolicyFlag',
				Cover_StartDate,
				Cover_EndDate,
				PolicyType,
				CASE WHEN PolicyType = 'C' THEN '' ELSE AssuredName END AS 'PolicyHolderName',
				CASE WHEN PolicyType = 'P' 
						THEN AssuredName 
						ELSE SubsidiaryName 
				END 
					AS EmployerName,
											
				'CCYYMMDD' AS 'EffectiveDate',
				CASE 
						WHEN PolicyType = 'P' 
								THEN AssuredAddress
						WHEN PolicyType = 'C' 
								THEN SubsidiaryAddress
						ELSE
								''
				END 
					AS 'SuppliedFullAddress',
											
				--'1' 'SuppliedAddressType',
				CASE
						WHEN PolicyType = 'P' 
							THEN Assured_ERNExempt
						WHEN PolicyType = 'C' 
							THEN Subsidiary_ERNExempt
						ELSE
								''
				END 
					AS 'ERNExemptFlag',
											
				CASE
						WHEN PolicyType = 'P' 
							THEN CONVERT(VARCHAR(20), Assured_EmployeeNumber)
						WHEN PolicyType = 'C' 
							THEN CONVERT(VARCHAR(20), Subsidiary_EmployeeNumber)
						ELSE
								''
				END 
					AS 'EmployerReferenceNumber',
											
				'T' AS 'TrailerRecordType',
				policysource,
				LineNumber,
				LocationID

		FROM 
				EDW_PREPROD.dbo.LKP_ELTO_Websure -- elto_report
								
		WHERE 
				policysource = 11  -- Websure
				AND ISNULL(AgreementType, '') IN ('OPEN MARKET', 'DECLARATION - DEC SIGNING', '')
				AND ISNULL(Attachment, 0) < 5000000
				AND Cover_StartDate < Cover_EndDate
				AND LEN(ISNULL(Assured_EmployeeNumber, 0)) <= 20
				--AND ISNULL(AssuredAddress, '') <> ''
				AND UPPER(country) = 'GB'
) web