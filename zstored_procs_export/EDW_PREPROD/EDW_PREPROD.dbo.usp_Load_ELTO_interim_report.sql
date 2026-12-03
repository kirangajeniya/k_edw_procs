-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_ELTO_interim_report


CREATE   PROCEDURE dbo.usp_Load_ELTO_interim_report

As

TRUNCATE TABLE dbo.interim_report;

INSERT INTO dbo.interim_report
(
	 [PolicyRecType]
    ,[Unique_Record_ID]
    ,[Current_InsurerID]
    ,[Original_InsurerID]
    ,[PolicyReference]
    ,[Broker_Reference_Number]
    ,[DummyPolicyFlag]
    ,[PolicyType]
    ,[PolicyHolderName]
    ,[EmployerName]
    ,[Cover_StartDate]
    ,[Cover_EndDate]
    ,[AddressLine]
    ,[SuppliedFullAddress]
    ,[SuppliedAddressType]
    ,[ERNExemptFlag]
    ,[EmployerReferenceNumber]
    ,[policysource]
    ,[org_PolicyReference]
    ,[LocationID]
    ,[LineNumber]
    ,[EndLine]
)
SELECT 
		'P' AS 'PolicyRecType',
		FORMAT(ROW_NUMBER() OVER (ORDER BY 
						res.policysource,
						org_PolicyReference,
						Broker_Reference_Number,
						LocationID,
						LineNumber,
						Cover_StartDate,
						Cover_EndDate,
						PolicyHolderName DESC
				),
				'000000000'
		)
			AS 'Unique Record ID',
          
    res.Current_InsurerID,
    res.[Original_Insurer ID],
    res.PolicyReference,
    res.Broker_Reference_Number,
    res.DummyPolicyFlag,
    PolicyType,
    
    REPLACE(REPLACE(REPLACE([PolicyHolderName], CHAR(10), ''), CHAR(13), ''), CHAR(9), '')     AS PolicyHolderName,
    REPLACE(REPLACE(REPLACE([EmployerName], CHAR(10), ''), CHAR(13), ''), CHAR(9), '')         AS EmployerName,
    CONVERT(VARCHAR(8), Cover_StartDate, 112)                                                     AS Cover_StartDate,
    CONVERT(VARCHAR(8), res.Cover_EndDate, 112)                                                   AS Cover_EndDate,
    CONVERT(VARCHAR(560), '')                                                                     AS AddressLine,
    
    -- 'CCYYMMDD'                                                                                 AS 'EffectiveDate',
    -- REPLACE(REPLACE([SuppliedFullAddress]  , CHAR(10),''),CHAR(13),'')                         AS [SuppliedFullAddress], 
    
    res.SuppliedFullAddress,
    
    CASE WHEN policytype = 'C' AND ISNULL(SuppliedFullAddress,'') = '' THEN 0 ELSE 1 END         AS SuppliedAddressType,

    -- REPLACE(REPLACE(REPLACE([ERNExemptFlag]      , CHAR(10),''),CHAR(13),''),CHAR(9),'')       AS [ERNExemptFlag],
    -- REPLACE(REPLACE(REPLACE([EmployerReferenceNumber], CHAR(10),''),CHAR(13),''),CHAR(9),'')   AS EmployerReferenceNumber
    REPLACE(REPLACE(REPLACE(
        CASE 
            WHEN ERNExemptFlag = 'N'
            AND ISNULL(EmployerReferenceNumber, '') = ''
                THEN ERNExemptFlag
        
            WHEN ERNExemptFlag = 'NP' 
            AND UPPER(EmployerReferenceNumber) = 'NOT PROVIDED'
                THEN '' 
                
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP') 
            AND ISNULL(EmployerReferenceNumber, '') <> ''
                THEN 'N' 
                
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP') 
            AND ISNULL(EmployerReferenceNumber, '') = ''
                THEN '' 
                
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP' OR ERNExemptFlag = 'N') 
            AND (UPPER(EmployerReferenceNumber) = 'EXEMPT' OR EmployerReferenceNumber = 'N/A - Exempt') 
                THEN 'Y' 
                
            WHEN ERNExemptFlag <> 'N' AND ERNExemptFlag <> 'Y' AND ERNExemptFlag <> 'NP'
            AND ISNULL(EmployerReferenceNumber, '') <> ''
                THEN 'rejected' 
                
            ELSE
                ERNExemptFlag
        END, 
        
        CHAR(10), ''), CHAR(13), ''), CHAR(9), ''
    ) 
      AS ERNExemptFlag,     


    REPLACE(REPLACE(REPLACE(
        CASE
            WHEN ERNExemptFlag = 'N' 
            AND ISNULL(EmployerReferenceNumber, '') = ''
                THEN 'Not Provided' 
            
            WHEN ERNExemptFlag = 'NP' 
            AND UPPER(EmployerReferenceNumber) = 'NOT PROVIDED'
                THEN '' 
            
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP') 
            AND ISNULL(EmployerReferenceNumber, '') <> '' 
                THEN EmployerReferenceNumber 
                
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP') 
            AND ISNULL(EmployerReferenceNumber, '') = ''
                THEN EmployerReferenceNumber 
                
            WHEN (ISNULL(ERNExemptFlag, '') = '' OR ERNExemptFlag = 'NP' OR ERNExemptFlag = 'N')
            AND (UPPER(EmployerReferenceNumber) = 'EXEMPT' OR EmployerReferenceNumber = 'N/A - Exempt') 
                THEN EmployerReferenceNumber
                
            WHEN ERNExemptFlag <> 'N' AND ERNExemptFlag <> 'Y' AND ERNExemptFlag <> 'NP'
            AND ISNULL(EmployerReferenceNumber, '') <> ''
                THEN 'rejected' 
                
            ELSE 
                EmployerReferenceNumber 
        END, 
        CHAR(10), ''), CHAR(13), ''), CHAR(9), ''
    ) 
      AS EmployerReferenceNumber, 
      
    -- res.policysource,
    policysource,
    org_PolicyReference,
    LocationID,
    LineNumber,
    '#' AS EndLine
FROM (
				SELECT *
				FROM dbo.INT_ELTO_Genius WITH (NOLOCK)
    
    UNION ALL

				SELECT *
				FROM dbo.INT_ELTO_OpenBox WITH (NOLOCK)

    UNION ALL

				SELECT *
				FROM dbo.INT_ELTO_Websure WITH (NOLOCK)

    UNION ALL

				SELECT *
				FROM dbo.INT_ELTO_VIPR WITH (NOLOCK)
) res



WHERE
    ----ISNULL(res.SuppliedFullAddress, '') <> ''
    (
           LEN(ISNULL(PolicyReference,         0)) <=  25
        AND LEN(ISNULL(Broker_Reference_Number, 0)) <=  30
        AND LEN(ISNULL(res.PolicyHolderName,    0)) <= 250
        AND LEN(ISNULL(res.EmployerName,        0)) <= 250
        AND LEN(ISNULL(res.SuppliedFullAddress, 0)) <= 600
    )

    AND 
	CONCAT(org_PolicyReference, res.org_broker_reference_number) In (
        SELECT CONCAT(PolicyReference , Broker_Reference_Number) 
        FROM  EDW_PREPROD.dbo.LKP_ELTO_GENIUS 		rep WITH (NOLOCK) 		-- XXX
        WHERE ISNULL(rep.AssuredAddress,'') <> ''
		union 
		SELECT CONCAT(PolicyReference , Broker_Reference_Number) 
        FROM  EDW_PREPROD.dbo.LKP_ELTO_OB 		rep WITH (NOLOCK) 		-- XXX
        WHERE ISNULL(rep.AssuredAddress,'') <> ''
		union 
		SELECT CONCAT(PolicyReference , Broker_Reference_Number) 
        FROM  EDW_PREPROD.dbo.LKP_ELTO_Websure 		rep WITH (NOLOCK)		-- XXX
        WHERE ISNULL(rep.AssuredAddress,'') <> ''  
		union 
		SELECT CONCAT(PolicyReference , Broker_Reference_Number) 
        FROM  EDW_PREPROD.dbo.LKP_ELTO_VIPR 		rep WITH (NOLOCK)		-- XXX
        WHERE ISNULL(rep.AssuredAddress,'') <> '' 
    )

	AND
	(ISNULL([Original_Insurer ID] ,'') != '')