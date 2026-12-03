-- Database: AW_SRC
-- Schema: Stat
-- Procedure: usp_load_lookup_ISO_Auto_NetRate


CREATE PROCEDURE stat.usp_load_lookup_ISO_Auto_NetRate
@AccountingPeriod VARCHAR(6)
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

	BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(Id), 0)
            FROM stat.lookup_ISO_Auto_NetRate;

		------temp table for risk feed.
		IF OBJECT_ID('tempdb.dbo.#UsRiskAuto_rsk_vin') IS NOT NULL 
		BEGIN 
			DROP TABLE #UsRiskAuto_rsk_vin
		END

		CREATE TABLE #UsRiskAuto_rsk_vin
		(
		PolicyNumber VARCHAR(20),
		RiskNumber VARCHAR(2),
		VIN VARCHAR(20)
		)

		INSERT INTO #UsRiskAuto_rsk_vin
		SELECT DISTINCT
			CONVERT(VARCHAR, PolicyNumber, 20) [PolicyNumber],
			RIGHT(CONVERT(VARCHAR(100), RiskID),2) AS[RiskNumber],
			CONVERT(VARCHAR(20),ISNULL(VIN, '??')) AS VIN
		FROM  EDW_PREPROD.aorta.UsRiskAuto rsk
		WHERE VIN NOT IN ( 'TBD', 'N/A')
			  AND rsk.GaragedSubdivision <> 'MA'

		MERGE INTO AW_SRC.stat.lookup_ISO_Auto_NetRate AS Target
		USING				   
		(SELECT
			HASHBYTES('MD5',  CONVERT(VARCHAR(150), NR.FileContent)) AS hasKey,
			EDW_Code,
			SUBSTRING(NR.FileContent,1,4)  AS [Company Number],				
			SUBSTRING(NR.FileContent,5,1)  AS [Transaction Type Code],			
			SUBSTRING(NR.FileContent,6,2)  AS  [Accounting Date], 				
			SUBSTRING(NR.FileContent,8,3)  AS [Inception Date],			
			SUBSTRING(NR.FileContent,11,3) AS [Transaction Effective Date],			
			SUBSTRING(NR.FileContent,14,3) AS [Transaction Expiration Date],			
			SUBSTRING(NR.FileContent,17,2) AS [State Code],			
			SUBSTRING(NR.FileContent,19,3) AS [Territory Code],			
			SUBSTRING(NR.FileContent,22,2) AS [Type of Policy Code],			
			SUBSTRING(NR.FileContent,24,3) AS [Annual Statement Line of Business Code],			
			SUBSTRING(NR.FileContent,27,3) AS [Commercial Statistical Plan (CSP) Subline Code],			
			SUBSTRING(NR.FileContent,30,6) AS [Classification Code],			
			SUBSTRING(NR.FileContent,36,1) AS [Reserved For Future Use],--[Limits Identifier],			
			'' AS [OTC Coverage Code],			
			''	AS [Coll Coverage Code],		
			'' AS [PIP Limit Code],			
			'' AS [PIP Deductible Code],			
			SUBSTRING(NR.FileContent,37,4) AS [Limits Codes],			
			SUBSTRING(NR.FileContent,41,1) AS [Reserved For Future Use 1 (194)],
			'' AS [Reserved For Future Use 1 (193)],				
			'' AS [PIP Rating Basis Code],			
			SUBSTRING(NR.FileContent,42,2) AS [Liability Deductible Code],			
			SUBSTRING(NR.FileContent,44,1) AS [State Exception Code],			
			'' AS [Driver Record Surcharge/OCN/Stated Amount],			
			'' AS [Anti-Theft Code],			
			SUBSTRING(NR.FileContent,45,3) AS [Price Bracket],			
			'' AS [Age Code/ Building and Open Lots],			
			''	AS [Value Per Rating Unit/ Stated Amount Indicator],		
			'' AS [Reserved For Future Use 3],			
			SUBSTRING(NR.FileContent,48,1) AS [Mechanical Lift Ind/Age/Stated Amount ID],	--[Age Code], 			
			SUBSTRING(NR.FileContent,49,3) AS [Zone/Ride Sharing Arrangements Indicator],--[Zone Rating Code],			
			'' AS [Price Bracket (Original Cost New/Stated Amount)],			
			'' AS [Number of Powered Vehicles on the Policy],			
			'' AS [Reserved For Future Use 4],			
			'' AS [Reserved For Future Use 2 (193)],			
			SUBSTRING(NR.FileContent,52,6) AS [Per Occurrence Limit],			
			SUBSTRING(NR.FileContent,58,1) AS [Reserved For Future Use 2 (194)],			
			SUBSTRING(NR.FileContent,59,1) AS [Rating Identification Code],			
			SUBSTRING(NR.FileContent,60,1) AS [Reserved For ISO Use],			
			SUBSTRING(NR.FileContent,61,5) AS [Deductible Amount (TX) / Zip Code (All Other)],--[Deductible Amount/Zip Code],			
			SUBSTRING(NR.FileContent,66,6) AS [Reserved For Future Use 212/No-Fault Limit-193/per Claim Limi 194 ],			
			SUBSTRING(NR.FileContent,72,2) AS [Transaction Effective Day],			
			SUBSTRING(NR.FileContent,74,2) AS [Transaction Expiration Day],			
			SUBSTRING(NR.FileContent,76,1) AS [MGA Indicator],			
			SUBSTRING(NR.FileContent,77,1) AS [Terrorism Coverage Code],			
			SUBSTRING(NR.FileContent,78,3) AS [Schedule Rating Modification],			
			SUBSTRING(NR.FileContent,81,7) AS [Exposure],			
			SUBSTRING(NR.FileContent,88,3) AS [Rating Modification Factor],			
			SUBSTRING(NR.FileContent,91,3) AS [Rate Departure Factor/Company Loss Cost Multiplier],--[Loss Cost Multiplier],			
			SUBSTRING(NR.FileContent,94,2) AS [Transaction ID],			
			SUBSTRING(NR.FileContent, 96,8) AS [Premium Amount],			
			(CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8)))) [Converted Premium Amount],			
			SUBSTRING(NR.FileContent, 105,8) AS [Premium Amount2],			
			(CONVERT(INT,EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 104,8)))) [Converted Premium Amount2],			
			SUBSTRING(NR.FileContent,112,6)  AS [NAICS code],			
			'' AS [SIC Code],			
			SUBSTRING(NR.FileContent,118,13) AS [Premium Record Identification],			
			SUBSTRING(NR.FileContent,131,20) AS [Positions For Company Use],	--[Company Use],			
			NR.AccountingPeriod,	--varchar(10)
			NR.FileContent,	--varchar(200)			
			SUBSTRING(NR.FileContent,1,4)+SUBSTRING(FileContent,17,2)+SUBSTRING(FileContent,118,13) AS CompSTPolicy,			
			SUBSTRING(NR.FileContent,118,13)+SUBSTRING(NR.FileContent,17,2) AS PolicyST,			
			CONVERT(VARCHAR(20),RFeed.VIN) AS VIN,
			CONVERT(DATETIME,	CASE 
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '0' 
				THEN '10' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '-'
				THEN '11' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '&'
				THEN '12' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				ELSE LEFT(SUBSTRING(NR.FileContent,11,3),1) + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				END) AS [TransactionEffDate]		
		FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
		LEFT JOIN #UsRiskAuto_rsk_vin RFeed ON RFeed.PolicyNumber = SUBSTRING(NR.FileContent,118,13) COLLATE SQL_Latin1_General_CP1_CI_AI
						AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(SUBSTRING(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS 
				LEFT JOIN (SELECT distinct
					INSURER_ISO,
					Insurer_Code,
					EDW_Code
					 FROM EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS 
					 WHERE Insurer_Code <>  'UNKNOWN'
				) ins ON ins.INSURER_ISO = SUBSTRING(NR.FileContent,1,4) COLLATE SQL_Latin1_General_CP1_CI_AS
		WHERE  SUBSTRING(NR.FileContent,24,3) = '194'
		       AND NR.AccountingPeriod = @AccountingPeriod

		UNION ALL

		SELECT  
		    HASHBYTES('MD5',  CONVERT(VARCHAR(150), NR.FileContent)) AS hasKey,
			EDW_Code,
			SUBSTRING(NR.FileContent,1,4)	AS [Company Number],
			SUBSTRING(NR.FileContent,5,1)	AS [Transaction Type Code],
			SUBSTRING(NR.FileContent,6,2)	AS [Accounting Date],
			SUBSTRING(NR.FileContent,8,3)	AS [Inception Date],
			SUBSTRING(NR.FileContent,11,3)	AS [Transaction Effective Date],
			SUBSTRING(NR.FileContent,14,3)	AS [Transaction Expiration Date],
			SUBSTRING(NR.FileContent,17,2)	AS [State Code],
			SUBSTRING(NR.FileContent,19,3)	AS [Territory Code],
			SUBSTRING(NR.FileContent,22,2)	AS [Type of Policy Code],
			SUBSTRING(NR.FileContent,24,3)	AS [Annual Statement Line of Business Code],
			SUBSTRING(NR.FileContent,27,3)	AS [Commercial Statistical Plan (CSP) Subline Code],
			SUBSTRING(NR.FileContent,30,6)	AS [Classification Code],
			SUBSTRING(NR.FileContent,36,1)	AS [Reserved For Future Use 1],
			SUBSTRING(NR.FileContent,37,3)	AS [OTC Coverage Code],
			SUBSTRING(NR.FileContent,40,3)	AS [Coll Coverage Code],
			'' AS [PIP Limit Code],	
			'' AS [PIP Deductible Code],	
			'' AS [Limits Codes],	
			SUBSTRING(NR.FileContent,43,1)	AS [Reserved For Future Use 2],
			'' AS [Reserved For Future Use 1 (193)],
			'' AS [PIP Rating Basis Code],	
			'' AS [Liability Deductible Code],	
			SUBSTRING(NR.FileContent,44,1)	AS [State Exception Code],
			'' AS [Driver Record Surcharge/OCN/Stated Amount],	
			SUBSTRING(NR.FileContent,45,1)	AS [Anti-Theft Code],
			'' AS [Price Bracket],	
			SUBSTRING(NR.FileContent,46,1)	AS [Age Code/ Building and Open Lots],
			SUBSTRING(NR.FileContent,47,1)	AS [Value Per Rating Unit/ Stated Amount Indicator],
			SUBSTRING(NR.FileContent,48,1)	AS [Reserved For Future Use 3],
			'' AS [Mechanical Lift Ind/Age/Stated Amount ID],	
			SUBSTRING(NR.FileContent,49,3)	AS [Zone/Ride Sharing Arrangements Indicator],
			SUBSTRING(NR.FileContent,52,3)	AS [Price Bracket (Original Cost New/Stated Amount)],
			SUBSTRING(NR.FileContent,55,2)	AS [Number of Powered Vehicles on the Policy],
			SUBSTRING(NR.FileContent,57,3)	AS [Reserved For Future Use 4],
			'' AS [Reserved For Future Use 2 (193)],	
			'' AS [Per Occurrence Limit],	
			'' AS [Reserved For Future Use 2 (194)],	
			SUBSTRING(NR.FileContent,59,1)	AS [Rating Identification Code],
			SUBSTRING(NR.FileContent,60,1)	AS [Reserved For ISO Use],
			SUBSTRING(NR.FileContent,61,5)	AS [Deductible Amount (TX) / Zip Code (All Other)],
			SUBSTRING(NR.FileContent,66,6) AS [Reserved For Future Use 212/No-Fault Limit-193/per Claim Limi 194 ],	
			SUBSTRING(NR.FileContent,72,2)	AS [Transaction Effective Day],
			SUBSTRING(NR.FileContent,74,2)	AS [Transaction Expiration Day],
			SUBSTRING(NR.FileContent,76,1)	AS [MGA Indicator],
			SUBSTRING(NR.FileContent,77,1)	AS [Terrorism Coverage Code],
			SUBSTRING(NR.FileContent,78,3)	AS [Schedule Rating Modification],
			SUBSTRING(NR.FileContent,81,7)	AS [Exposure],
			SUBSTRING(NR.FileContent,88,3)	AS [Rating Modification Factor],
			SUBSTRING(NR.FileContent,91,3)	AS [Rate Departure Factor/Company Loss Cost Multiplier],
			SUBSTRING(NR.FileContent,94,2)	AS [Transaction ID],
			SUBSTRING(NR.FileContent,96,8)	AS [Premium Amount],
			CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8))) AS [Converted Premium Amount],	
			SUBSTRING(NR.FileContent,105,8) AS [Premium Amount2],	
			CONVERT(INT,EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 104,8)))  [Converted Premium Amount2],	
			SUBSTRING(NR.FileContent,112,3) AS [NAICS Code],	
			SUBSTRING(NR.FileContent,115,3) AS [SIC Code],	
			SUBSTRING(NR.FileContent,118,13) AS [Premium Record Identification],	
			SUBSTRING(NR.FileContent,131,20) AS [Positions For Company Use],	
			NR.AccountingPeriod,	--varchar(10)
			NR.FileContent,	--varchar(200)
			SUBSTRING(NR.FileContent,1,4)+SUBSTRING(NR.FileContent,17,2)+SUBSTRING(NR.FileContent,118,13) AS CompSTPolicy,	--varchar(35)
			SUBSTRING(NR.FileContent,118,13)+SUBSTRING(NR.FileContent,17,2) AS PolicyST,	--varchar(16)
			CONVERT(VARCHAR(20), Rfeed.VIN) AS VIN,
			CONVERT(DATETIME,	CASE 
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '0' 
				THEN '10' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '-'
				THEN '11' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '&'
				THEN '12' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				ELSE LEFT(SUBSTRING(NR.FileContent,11,3),1) + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				END) AS [TransactionEffDate]

			FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
			LEFT JOIN #UsRiskAuto_rsk_vin RFeed ON RFeed.PolicyNumber = SUBSTRING(NR.FileContent,118,13) COLLATE SQL_Latin1_General_CP1_CI_AI
							AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(SUBSTRING(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS 
			LEFT JOIN (SELECT distinct
					INSURER_ISO,
					Insurer_Code,
					EDW_Code
					 FROM EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS 
					 WHERE Insurer_Code <>  'UNKNOWN'
				) ins ON ins.INSURER_ISO = SUBSTRING(NR.FileContent,1,4) COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE SUBSTRING(FileContent,24,3) = '212'
			  AND NR.AccountingPeriod = @AccountingPeriod

			UNION ALL 

			SELECT
			HASHBYTES('MD5',  CONVERT(VARCHAR(150), NR.FileContent)) AS hasKey,
			EDW_Code,
			SUBSTRING(NR.FileContent,1,4)  AS [Company Number],									
			SUBSTRING(NR.FileContent,5,1)  AS [Transaction Type Code],									
			SUBSTRING(NR.FileContent,6,2)  AS [Accounting Date],									
			SUBSTRING(NR.FileContent,8,3)  AS [Inception Date],									
			SUBSTRING(NR.FileContent,11,3) AS [Transaction Effective Date],									
			SUBSTRING(NR.FileContent,14,3) AS [Transaction Expiration Date],									
			SUBSTRING(NR.FileContent,17,2) AS [State Code],									
			SUBSTRING(NR.FileContent,19,3) AS [Territory Code],									
			SUBSTRING(NR.FileContent,22,2) AS [Type of Policy Code],									
			SUBSTRING(NR.FileContent,24,3) AS [Annual Statement Line of Business Code],									
			SUBSTRING(NR.FileContent,27,3) AS [Commercial Statistical Plan (CSP) Subline Code],									
			SUBSTRING(NR.FileContent,30,6) AS [Classification Code],									
			SUBSTRING(NR.FileContent,36,1) AS [Reserved For Future Use],									
			'' AS [OTC Coverage Code],									
			''	AS [Coll Coverage Code],								
			SUBSTRING(NR.FileContent,37,2) AS [PIP Limit Code],									
			SUBSTRING(NR.FileContent,39,1) AS [PIP Deductible Code],									
			'' AS [Limits Codes],		
			'' AS [Reserved For Future Use 1 (194)],							
			SUBSTRING(NR.FileContent,40,3) AS [Reserved For Future Use 1 (193)],								
			SUBSTRING(NR.FileContent,43,1) AS [PIP Rating Basis Code],									
			'' AS [Liability Deductible Code],									
			SUBSTRING(NR.FileContent,44,1) AS [State Exception Code],									
			SUBSTRING(NR.FileContent,45,3) AS [Driver Record Surcharge/OCN/Stated Amount],									
			'' AS [Anti-Theft Code],									
			'' AS [Price Bracket],									
			'' AS [Age Code/ Building and Open Lots],									
			''	AS [Value Per Rating Unit/ Stated Amount Indicator],								
			'' AS [Reserved For Future Use 3],									
			SUBSTRING(NR.FileContent,48,1) AS [Mechanical Lift Ind/Age/Stated Amount ID],									
			SUBSTRING(NR.FileContent,49,3) AS [Zone/Ride Sharing Arrangements Indicator],								
			'' AS [Price Bracket (Original Cost New/Stated Amount)],									
			SUBSTRING(NR.FileContent,52,2) AS [Number of Powered Vehicles on the Policy],									
			'' AS [Reserved For Future Use 4],									
			SUBSTRING(NR.FileContent,54,5) AS [Reserved For Future Use 2 (193)],									
			'' AS [Per Occurrence Limit],									
			'' AS [Reserved For Future Use 2 (194)],									
			SUBSTRING(NR.FileContent,59,1) AS [Rating Identification Code],									
			SUBSTRING(NR.FileContent,60,1) AS [Reserved For ISO Use],									
			SUBSTRING(NR.FileContent,61,5) AS [Deductible Amount (TX) / Zip Code (All Other)],								
			SUBSTRING(NR.FileContent,66,6) AS [Reserved For Future Use 212/No-Fault Limit-193/per Claim Limi 194 ],									
			SUBSTRING(NR.FileContent,72,2) AS [Transaction Effective Day],									
			SUBSTRING(NR.FileContent,74,2) AS [Transaction Expiration Day],									
			SUBSTRING(NR.FileContent,76,1) AS [MGA Indicator],									
			SUBSTRING(NR.FileContent,77,1) AS [Terrorism Coverage Code],									
			SUBSTRING(NR.FileContent,78,3) AS [Schedule Rating Modification],									
			SUBSTRING(NR.FileContent,81,7) AS [Exposure],									
			SUBSTRING(NR.FileContent,88,3) AS [Rating Modification Factor],									
			SUBSTRING(NR.FileContent,91,3) AS [Rate Departure Factor/Company Loss Cost Multiplier],									
			SUBSTRING(NR.FileContent,94,2) AS [Transaction ID],									
			SUBSTRING(NR.FileContent, 96,8) AS [Premium Amount],									
			CONVERT(INT, EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 96,8))) AS [Converted Premium Amount],									
			SUBSTRING(NR.FileContent, 105,8) AS [Premium Amount2],									
			CONVERT(INT,EDW_PREPROD.[dbo].[udfConvertSignedNumeric](SUBSTRING(NR.FileContent, 104,8)))  [Converted Premium Amount2],									
			'' AS [NAICS Code],									
			SUBSTRING(NR.FileContent,112,6)  AS [SIC Code],									
			SUBSTRING(NR.FileContent,118,13) AS [Premium Record Identification],									
			SUBSTRING(NR.FileContent,131,20) AS [Positions For Company Use],									
			NR.AccountingPeriod,	--varchar(10)
			NR.FileContent,	--varchar(200)									
			SUBSTRING(NR.FileContent,1,4)+SUBSTRING(NR.FileContent,17,2)+SUBSTRING(NR.FileContent,118,13) AS CompSTPolicy,									
			SUBSTRING(NR.FileContent,118,13)+SUBSTRING(NR.FileContent,17,2) AS PolicyST,									
			CONVERT(VARCHAR(20), Rfeed.VIN) AS VIN,
			CONVERT(DATETIME,	CASE 
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '0' 
				THEN '10' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '-'
				THEN '11' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				WHEN LEFT(SUBSTRING(NR.FileContent,11,3),1) = '&'
				THEN '12' + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				ELSE LEFT(SUBSTRING(NR.FileContent,11,3),1) + '/01/' + RIGHT(SUBSTRING(NR.FileContent,11,3),2)
				END) AS [TransactionEffDate]								

			FROM AW_SRC.stat.Lookup_NetRate_Submission_ISOAuto NR
			LEFT JOIN #UsRiskAuto_rsk_vin RFeed ON RFeed.PolicyNumber = SUBSTRING(NR.FileContent,118,13) COLLATE SQL_Latin1_General_CP1_CI_AI
							AND RFeed.RiskNumber = CONVERT(VARCHAR(2),SUBSTRING(SUBSTRING(NR.FileContent,131,20), 5,2)) COLLATE SQL_Latin1_General_CP1_CI_AS
					LEFT JOIN (SELECT distinct
									INSURER_ISO,
									Insurer_Code,
									EDW_Code
								FROM EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS 
								WHERE Insurer_Code <>  'UNKNOWN'
				) ins ON ins.INSURER_ISO = SUBSTRING(NR.FileContent,1,4) COLLATE SQL_Latin1_General_CP1_CI_AS
			WHERE SUBSTRING(NR.FileContent,24,3) = '193'
			  AND NR.AccountingPeriod = @AccountingPeriod
		
			  )AS Source
			  
			  ON Target.hasKey = Source.hasKey AND Target.AccountingPeriod = Source.AccountingPeriod
			  WHEN NOT MATCHED BY TARGET THEN 
			INSERT
			([hasKey]
			,EDW_Code
           ,[Company Code]
           ,[Transaction Type Code]
           ,[Accounting Date]
           ,[Inception Date]
           ,[Transaction Effective Date]
           ,[Transaction Expiration Date]
           ,[State Code]
           ,[Territory Code]
           ,[Type of Policy Code]
           ,[ASLOB]
           ,[Subline Code]
           ,[Classification Code]
           ,[Limits Identifier]
           ,[OTC Coverage Code]
           ,[Coll Coverage Code]
           ,[PIP Limit Code]
           ,[PIP Deductible Code]
           ,[Limits Codes]
           ,[Reserved For Future Use 1 (212/194)]
           ,[Reserved For Future Use 1 (193)]
           ,[PIP Rating Basis Code]
           ,[Liability Deductible Code]
           ,[State Exception Code]
           ,[Driver Record Surcharge/OCN/Stated Amount]
           ,[Anti-Theft Code]
           ,[Price Bracket]
           ,[Age Code/ Building and Open Lots]
           ,[Value Per Rating Unit/ Stated Amount Indicator]
           ,[Reserved For Future Use 3 (212)]
           ,[Age Code]
           ,[Zone Rating Code]
           ,[Price Bracket (Original Cost New/Stated Amount)]
           ,[Number of Powered Vehicles on the Policy]
           ,[Reserved For Future Use 4 (212)]
           ,[Reserved For Future Use 2 (193)]
           ,[Per Occurrence Limit]
           ,[Reserved For Future Use 2 (194)]
           ,[Rating Identification Code]
           ,[Reserved For ISO Use]
           ,[Deductible Amount/Zip Code]
           ,[Reserved For Future Use 212/No-Fault Limit-193/per Claim Limi 194 ]
           ,[Transaction Effective Day]
           ,[Transaction Expiration Day]
           ,[MGA Indicator]
           ,[Terrorism Coverage Code]
           ,[Schedule Rating Modification]
           ,[Exposure]
           ,[Rating Modification Factor]
           ,[Loss Cost Multiplier]
           ,[Transaction ID]
           ,[Premium Amount]
           ,[Converted Premium Amount]
           ,[Premium Amount2]
           ,[Converted Premium Amount2]
           ,[NAIC/SIC code]
           ,[SIC]
           ,[Premium Record Identification]
           ,[Company Use]
           ,[AccountingPeriod]
           ,[FileContent]
           ,[CompSTPolicy]
           ,[PolicyST]
           ,[VIN]
		   ,TransactionEffDate)
		VALUES
		   (source.hasKey,
		    Source.EDW_Code,
			source.[Company Number],
			source.[Transaction Type Code],
			source.[Accounting Date],
			source.[Inception Date],
			source.[Transaction Effective Date],
			source.[Transaction Expiration Date],
			source.[State Code],
			source.[Territory Code],
			source.[Type of Policy Code],
			source.[Annual Statement Line of Business Code],
			source.[Commercial Statistical Plan (CSP) Subline Code],
			source.[Classification Code],
			source.[Reserved For Future Use],
			source.[OTC Coverage Code],
			source.[Coll Coverage Code],
			source.[PIP Limit Code],	
			source.[PIP Deductible Code],	
			source.[Limits Codes],	
			source.[Reserved For Future Use],
			source.[Reserved For Future Use 1 (193)],
			source.[PIP Rating Basis Code],	
			source.[Liability Deductible Code],	
			source.[State Exception Code],
			source.[Driver Record Surcharge/OCN/Stated Amount],	
			source.[Anti-Theft Code],
			source.[Price Bracket],	
			source.[Age Code/ Building and Open Lots],
			source.[Value Per Rating Unit/ Stated Amount Indicator],
			source.[Reserved For Future Use 3], -- 48,1
			source.[Mechanical Lift Ind/Age/Stated Amount ID],	
			source.[Zone/Ride Sharing Arrangements Indicator],
			source.[Price Bracket (Original Cost New/Stated Amount)],
			source.[Number of Powered Vehicles on the Policy],
			source.[Reserved For Future Use 4],
			source.[Reserved For Future Use 2 (193)],	
			source.[Per Occurrence Limit],	
			source.[Reserved For Future Use 2 (194)],	
			source.[Rating Identification Code],
			source.[Reserved For ISO Use],
			source.[Deductible Amount (TX) / Zip Code (All Other)],
			source.[Reserved For Future Use 212/No-Fault Limit-193/per Claim Limi 194 ],	
			source.[Transaction Effective Day],
			source.[Transaction Expiration Day],
			source.[MGA Indicator],
			source.[Terrorism Coverage Code],
			source.[Schedule Rating Modification],
			source.[Exposure],
			source.[Rating Modification Factor],
			source.[Rate Departure Factor/Company Loss Cost Multiplier],
			source.[Transaction ID],
			source.[Premium Amount],
			source.[Converted Premium Amount],	
			source.[Premium Amount2],	
			source.[Converted Premium Amount2],	
			source.[NAICS Code],	
			source.[SIC Code],	
			source.[Premium Record Identification],	
			source.[Positions For Company Use],	
			source.AccountingPeriod,	--varchar(10)
			source.FileContent,	--varchar(200)
			source.CompSTPolicy,	--varchar(35)
			source.PolicyST,	--varchar(16)
			source.VIN,				
			Source.TransactionEffDate
		   );


	/*Delete temp table*/
	IF OBJECT_ID('tempdb.dbo.#UsRiskAuto_rsk_vin') IS NOT NULL 
		BEGIN 
			DROP TABLE #UsRiskAuto_rsk_vin
		END

	 /*Gather info for etl_controller*/
            SELECT @v_rows_processed = COUNT(*)
            FROM AW_SRC.stat.lookup_ISO_Auto_NetRate (NOLOCK)
            WHERE insertdate >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading stat.lookup_ISO_Auto_NetRate between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                  + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.';


            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;


