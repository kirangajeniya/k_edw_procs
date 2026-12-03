-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_hongkong_treaty


--EXEC dbo.usp_load_hongkong_treaty
--SELECT * FROM dbo.accumulation_policies
--SELECT * FROM dbo.accumulation_locations
--SELECT * FROM aw_stg.horizon.horizon_locations
--SELECT * FROM aw_src.horizon.horizon_location_movements
--SELECT * FROM dbo.hongkong_treaty
--TRUNCATE TABLE dbo.hongkong_treaty

CREATE PROCEDURE dbo.usp_load_hongkong_treaty
AS

	/*****************************************************************************
	**		Name:	dbo.usp_load_hongkong_treaty
	**		Desc:	Loads dbo.hongkong_treaty using Genius and Horizon data.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **		03/07/2016	Robert Mc Gonigle  Initial version.
	**                                   AccuRev 1936. INC0264732, CCB #6302.
	**	  04/05/2016  Robert Mc Gonigle  Added some fields and renamed others.
	**                                   Revised load query.
	**                                   AccuRev 2064. INC0275916, CCB #6606.
	**    04/12/2016  Robert Mc Gonigle  Added horizon_reference_number.
	**                                   Populated some Genius fields.
	**                                   AccuRev 2102. INC0277394, CCB #6655.
  **    07/26/2016  Robert Mc Gonigle  Updated so that only 'booked' Genius policies are included.
  **                                   AccuRev 2602. INC0301358, CCB #7249.
  **    12/13/2016  Robert Mc Gonigle  Updated so that only HK policies are included
  **                                   when joining to accumulation_policies.
  **                                   AccuRev 3111. INC0334782, CCB #7914.  
	******************************************************************************/
  
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN

        BEGIN TRY 

            --Put the data into a temporary table first, this will make it easier for us
            --to make some changes later.
            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.#hongkong_treaty') )
                DROP TABLE #hongkong_treaty;

            CREATE TABLE #hongkong_treaty
            (   
	           raw_location_movement_key INT NULL,
	           [RiskID] [NVARCHAR](50) NULL,
	           [LocationID] [VARCHAR](60) NULL,
             [EML_block_code] [NVARCHAR](150) NULL,
             [horizon_reference_number] [VARCHAR](150) NULL,
             [assured_name] [VARCHAR](100) NULL,
             policy_number nvarchar(50),
             policy_type_code nvarchar(50),
             assumed_or_direct_flag varchar(1),
             latitude decimal(10,6) NULL,
             longitude decimal(10,6) NULL,
             endorsement_effective_date DATETIME,
             commencement_date DATETIME,
             expiry_date DATETIME,
             transaction_date datetime,
             accounting_period_date datetime,
             fx_period_date datetime,
             sum_insured_total_100Percent MONEY,-- total sum insured (SumOfSum InsuredOfSum in spec)
             sum_insured_100Percent MONEY,-- sum insured (movement) (SI Movement in spec) 
             sum_insured_fac_out_100Percent MONEY,--fac out sum insured (SumOfFac Out SI in spec)
             sum_insured_net_fac_100Percent MONEY,--net fac sum insured (Net of Fac S/I in spec)
             gross_written_premium_100Percent MONEY,--GWP (GWP OfSum in spec)
             premium_ri_out_100Percent MONEY,--RI out premium (SumOfR/I out Premium in spec)
             premium_net_fac_100Percent MONEY,--net fac premium (SumOf Net of Fac Premium in spec)
             sum_insured_total MONEY,
             sum_insured MONEY,
             sum_insured_fac_out MONEY,
             sum_insured_net_fac MONEY,
             gross_written_premium MONEY,
             premium_ri_out MONEY,
             premium_net_fac MONEY,                       
             location_currency nvarchar(10) NULL,
             underwriting_year INT,
             awac_percentage decimal(19,12),
	           policy_system varchar(10),
	           booked_flag bit NULL
	          )
            
            INSERT INTO #hongkong_treaty
                       (raw_location_movement_key
                       ,[RiskID]
	                     ,[LocationID]
	                     ,[EML_block_code]
	                     ,[horizon_reference_number]
                       ,[assured_name]
                       ,[policy_number]
                       ,[policy_type_code]
                       ,[assumed_or_direct_flag]
                       ,latitude
                       ,longitude
                       ,[endorsement_effective_date]
                       ,[commencement_date]
                       ,[expiry_date]
                       ,[transaction_date]
                       ,[accounting_period_date]
                       ,fx_period_date
                       ,sum_insured_total_100Percent
                       ,sum_insured_100Percent
                       ,sum_insured_net_fac_100Percent
                       ,sum_insured_fac_out_100Percent
                       ,gross_written_premium_100Percent
                       ,premium_net_fac_100Percent
                       ,premium_ri_out_100Percent
                       ,sum_insured_total
                       ,sum_insured
                       ,sum_insured_fac_out
                       ,sum_insured_net_fac
                       ,gross_written_premium
                       ,premium_ri_out
                       ,premium_net_fac
                       ,location_currency
                       ,[underwriting_year]
                       ,[awac_percentage]
                       ,[policy_system]
                       )
                      SELECT
                        raw_location_movement_key
                       ,Risk_id AS RiskID
	                     ,location_id AS [LocationID]
	                     ,[EML_block_code]
	                     ,[horizon_reference_number]
                       ,[assured_name]
                       ,[policy_number]
                       ,policy_type_code AS [policy_type_code]
                       ,AssumedDirectFlag AS [assumed_or_direct_flag]
                       ,latitude
                       ,longitude
                       ,CASE WHEN endorsement_date IS NULL THEN InceptionDate
                             WHEN endorsement_date = CAST('1900-01-01 00:00:00.000' AS DATETIME) THEN InceptionDate
                             ELSE endorsement_date END AS [endorsement_effective_date]
                       ,InceptionDate AS [commencement_date]
                       ,ExpiryDate AS [expiry_date]
                       ,[transaction_date]
                       ,[accounting_period_date]
                       ,fx_period_date
                       ,TotalSumInsured AS sum_insured_total_100Percent
                       ,sum_insured AS sum_insured_100Percent
                       ,sum_insured_net_fac AS sum_insured_net_fac_100Percent
                       ,sum_insured_fac_out AS sum_insured_fac_out_100Percent
                       ,gross_written_premium AS gross_written_premium_100Percent
                       ,premium_net_fac AS premium_net_fac_100Percent
                       ,premium_ri_out AS premium_ri_out_100Percent
                       ,(TotalSumInsured * AW_share) AS sum_insured_total
                       ,(sum_insured * AW_share) AS sum_insured
                       ,(sum_insured_fac_out * AW_share) AS sum_insured_fac_out
                       ,(sum_insured_net_fac * AW_share) AS sum_insured_net_fac
                       ,(gross_written_premium * AW_share) AS gross_written_premium
                       ,(premium_ri_out * AW_share) AS premium_ri_out
                       ,(premium_net_fac * AW_share) AS premium_net_fac
                       ,location_currency
                       ,DATEPART(YEAR,InceptionDate) AS underwriting_year
                       ,AW_share AS [awac_percentage]
                       ,'Horizon' AS [policy_system]
                    FROM    ( SELECT
                                        --HL.raw
                                        --HBI.*,HL.TotalSumInsured,HBI.RSAProducingOffice,
                                        ISNULL(REPLACE(HL.EMLBlockCode, ' ',
                                                       ''), '') AS 'EML_block_code' ,
                                        --ISNULL(HD.PolicyAttachment, 0) AS 'attachment_point' ,
                                        pol.policy_number ,
                                        --CAST ('genius_policy_number' AS VARCHAR(50)) AS policy_number ,
                                        --'SIN' AS 'producing_operation' ,
    						
            --HMLR.Description AS 'Policy.producingOffice' ,
                                        CONVERT(VARCHAR(19), GETDATE(), 126) AS 'inception_date' ,
                                        CONVERT(VARCHAR(19), HBI.ExpiryDate, 126) AS 'expiry_date' ,
                                        HRI.RiskID AS 'risk_id' ,
                                        'PRP' AS 'line_of_business' ,
                                        REPLACE(REPLACE(HCI.InsuredName, ',',
                                                        ''), '"', ' ') AS 'assured_name' ,
                                --ISNULL(HD.RSASignedLine, 0) / 100 AS 'AW_share' ,
                                        HD.PolicyCurrency AS 'policy_currency' ,
                                        ISNULL(( SELECT UserName
                                                 FROM   AW_STG.horizon.tUser
                                                 WHERE  UserID = HBI.Underwriter
                                               ), '') AS 'underwriter_name' ,
                                        'HOR' AS 'policy_system' ,
                                        HL.LocationID AS 'location_id' ,
                                        CASE HL.InceptionDate
                                          WHEN '1900-01-01 00:00:00'
                                          THEN CONVERT(VARCHAR(19), GETDATE(), 126)
                                          ELSE CONVERT(VARCHAR(19), HL.InceptionDate, 126)
                                        END AS 'location_effective_date' ,
                                        CASE HL.ExpiryDate
                                          WHEN '1900-01-01 00:00:00'
                                          THEN CONVERT(VARCHAR(19), DATEADD(DAY,
                                                              1,
                                                              HBI.ExpiryDate), 126)
                                          ELSE CONVERT(VARCHAR(19), HL.ExpiryDate, 126)
                                        END AS 'location_deletion_date' ,
                                        '' AS 'building_name' ,
                                        '' AS 'building_number' ,
                                        '' AS 'street_name' ,
                                        '' AS 'city' ,
                                        ISNULL(HL.Country, '') AS 'country' ,
                                        ISNULL(HL.ZipCode, '') AS 'zipcode' ,
                                        HL.Long AS 'longitude' ,
                                        HL.Lat AS 'latitude' ,
                                        '' AS 'geocode_source' ,
                                        CASE WHEN ( HMGCA.Description = ''
                                                    OR HMGCA.Description IS NULL
                                                  ) THEN HL.GeocodeAccuracy
                                             ELSE HMGCA.Description
                                        END AS 'geocode_accuracy' ,
                                        ISNULL(REPLACE(REPLACE(REPLACE(REPLACE(HL.Address,
                                                              ';', ''), '"',
                                                              ' '), CHAR(13),
                                                              ''), CHAR(10),
                                                       ''), '') AS 'address' ,
                                        '' AS 'occupancy_code' ,
                                        ISNULL(HL.Occupancy, '') AS 'occupancy_description' ,
                                        CASE HL.AcceptanceCategory
                                          WHEN 0 THEN ''
                                          ELSE CAST(HL.AcceptanceCategory AS VARCHAR)
                                        END AS 'acceptance_category' ,
                                        ISNULL(HL.IntemnityPeriod, 0) AS 'indemnity_period' ,
                                        HL.BuildingSumInsured AS 'building_sum_insured_orig' ,
                                        HL.Stocks AS 'stock_sum_insured_orig' ,
                                        ISNULL(HL.Contents, 0)
                                        + ISNULL(HL.Other, 0) AS 'business_sum_insured_orig' ,
                                        ISNULL(HL.BuildingSumInsured, 0)
                                        + ISNULL(HL.Other, 0)
                                        + ISNULL(HL.Stocks, 0)
                                        + ISNULL(HL.Contents, 0)
                                        + ISNULL(HL.AICOW, 0)
                                        + ISNULL(HL.BIOther, 0)
                                        + ISNULL(HL.GrossProfit, 0) AS 'total_sum_insured_orig' ,
                                        ( HL.TotalSumInsured
                                          - HL.SumInsuredNetFac )
                                        / ( ISNULL(HL.BuildingSumInsured, 0)
                                            + ISNULL(HL.Other, 0)
                                            + ISNULL(HL.Stocks, 0)
                                            + ISNULL(HL.Contents, 0)
                                            + ISNULL(HL.AICOW, 0)
                                            + ISNULL(HL.BIOther, 0)
                                            + ISNULL(HL.GrossProfit, 0) ) AS fac_ratio ,
                                        HL.PDTotal --* ( ISNULL(HL.EMLPD, 0) / 100 ) 
								AS 'gross_EML_PD_orig' ,
                                        HL.BITotal --* ( ISNULL(HL.EMLBI, 0) / 100 ) 
								AS 'gross_EML_BI_orig' ,
                                        ISNULL(HL.EMLPD, 0) AS 'EML_percent_PD' ,
                                        ISNULL(HL.EMLBI, 0) AS 'EML_percent_BI' ,
                                        HL.LocationCurrency AS 'location_currency' ,
                                        HL.TotalSumInsured
                                        - HL.SumInsuredNetFac AS fac_out_sum_insured ,
                                        HBI.RiskID AS 'horizon_reference_number' ,
                                        '' AS 'Reinsurance Flag' ,
                                        '' AS 'release_flag' ,
                                        0.00 AS 'block_surplus' ,
                                        HL.EffectiveDate AS endorsement_date ,
                                        HL.SumInsuredNetFac ,
                                        HL.PremiumNetFac AS net_of_fac_premium_original ,
                                        HL.SumInsuredNetFac AS net_of_fac_sum_insured_original ,
                                        ISNULL(pol.AW_share, '100') / 100 AS AW_share ,
                                        HL.accounting_period_date ,
                                        HL.fx_period_date ,
                                        HL.transaction_date ,
                                        HL.TotalSumInsured 
                                        
, sum_insured = HL.TotalSumInsured + ISNULL(reversals.TotalSumInsured, 0)
, sum_insured_net_fac = HL.SumInsuredNetFac + ISNULL(reversals.SumInsuredNetFac, 0)
, sum_insured_fac_out = ((HL.TotalSumInsured + ISNULL(reversals.TotalSumInsured, 0)) - (HL.SumInsuredNetFac + ISNULL(reversals.SumInsuredNetFac, 0)))
, gross_written_premium = HL.PremiumAmount + ISNULL(reversals.PremiumAmount, 0)
, premium_net_fac = HL.PremiumNetFac + ISNULL(reversals.PremiumNetFac, 0)
, premium_ri_out = ((HL.PremiumAmount + ISNULL(reversals.PremiumAmount, 0))
  - (HL.PremiumNetFac + ISNULL(reversals.PremiumNetFac, 0)))
                                          
                                       , HL.raw_location_movement_key
                                       , genius.AssumedDirectFlag
                                       , genius.PolicyForm AS policy_type_code
                                       , genius.InceptionDate
                                       , genius.ExpiryDate
                              FROM      AW_STG.horizon.Horizon_CustomerInformation HCI
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_ProgramInformation HPI ON HPI.CustomerID = HCI.CustomerID
                                                              AND HPI.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_RiskInformation HRI ON HRI.ProgramID = HPI.ProgramID
                                                              AND HRI.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_BasicInformation HBI ON HBI.RiskID = HRI.RiskID
                                                              AND HBI.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Details HD ON HD.RiskID = HRI.RiskID
                                                              AND HD.Active = 1
                                        INNER JOIN AW_SRC.horizon.horizon_location_movements HL ON HL.RiskID = HRI.RiskID
                                                              AND HL.Active = 1
                                                              
LEFT JOIN aw_src.horizon.horizon_location_movements expired
ON HL.LocationID = expired.LocationID
AND HL.insert_datetime = expired.end_datetime
LEFT JOIN aw_src.horizon.horizon_location_movements reversals
ON expired.LocationID = reversals.LocationID
AND expired.raw_location_movement_key = reversals.reversal_of
AND reversals.is_reversal = 1


                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Extensions HE ON HE.RiskID = HRI.RiskID
                                                              AND HE.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_FinancialDetails_Aggregation HFA ON HFA.RiskID = HRI.RiskID
                                                              AND HFA.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Notes HN ON HN.RiskID = HRI.RiskID
                                                              AND HN.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Master_Common HMLR ON HMLR.ColumnName = 'RSA Producing Office'
                                                              AND HMLR.Code = HBI.RSAProducingOffice
                                                              AND HMLR.Active = 1
                                        LEFT OUTER JOIN AW_STG.horizon.Horizon_Master_Common HMGCA ON HMGCA.ColumnName = 'GeoCodeAccuracy'
                                                              AND HMGCA.Code = HL.GeocodeAccuracy
                                                              AND HMGCA.Active = 1
                                        JOIN EDW_PREPROD..accumulation_policies pol ON HBI.RiskID = pol.horizon_reference_number COLLATE DATABASE_DEFAULT
                                                              AND pol.policy_system = 'GENIUS'
                                                              AND pol.producing_operation IN ('HKG', 'HNGKAST')
                                                              
LEFT JOIN (SELECT  MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
        EDW_Staging.dbo.udfOconv(MAICDT) InceptionDate ,
        EDW_Staging.dbo.udfOconv(MAEKDT) ExpiryDate ,
        MAMA1V AssumedDirectFlag ,
        MAMABN BranchCode ,
        zhav.AVAVDS PolicyForm ,
        c1.C1C1CD ProductDepartmentCode ,
        c1.C1C1DS ProductDepartmentName ,
        c2.C2C2CD LOBCode ,
        c2.C2C2DS LOBName
FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value zhav ON MAMA2V = AVAVCD
                                                              AND MAMA2W = AVVLCD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON MAMANU = zusf.SFMANU
                                                              AND MAMASE = zusf.SFMASE
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC1DF00_Class1 c1 ON c1.C1C1CD = zusf.SFC1CD
        LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = zusf.SFC2CD
WHERE   MAMABN IN ( 'singast', 'hngkast' ) )  genius
ON pol.policy_number = genius.PolicyNumber
                              WHERE     HL.Active = 1
                                        AND HL.CreatedDate > '2016-03-08'
                                        --AND ( ISNULL(HL.BuildingSumInsured, 0)
                                        --      + ISNULL(HL.Other, 0)
                                        --      + ISNULL(HL.Stocks, 0)
                                        --      + ISNULL(HL.Contents, 0)
                                        --      + ISNULL(HL.AICOW, 0)
                                        --      + ISNULL(HL.BIOther, 0)
                                        --      + ISNULL(HL.GrossProfit, 0) != 0 )
                                        AND HL.is_reversal = 0
                                        AND HL.EMLBlockCode != ''
                            ) AS o;

            -- Policies that have a statistics entry can be described as 'booked'.
            -- We only want to include booked policies in the hk treaty report.
            UPDATE hkt
            SET booked_flag = CASE WHEN ZSE0.E0E0CD IS NULL THEN 0 ELSE 1 END
            FROM SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
            JOIN #hongkong_treaty hkt
            ON zuma.MAPORF = hkt.policy_number
            LEFT JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
            ON E0MANU = zuma.MAMANU
             AND ZSE0.E0MASE = zuma.MAMASE

            BEGIN TRANSACTION
            
            -- Now truncate the load the real table
            TRUNCATE TABLE dbo.hongkong_treaty

            INSERT INTO [EDW_PREPROD].[dbo].[hongkong_treaty]
                       (raw_location_movement_key
                       ,[RiskID]
	                     ,[LocationID]
	                     ,[EML_block_code]
	                     ,[horizon_reference_number]
                       ,[assured_name]
                       ,[policy_number]
                       ,[policy_type_code]
                       ,[assumed_or_direct_flag]
                       ,latitude
                       ,longitude
                       ,[endorsement_effective_date]
                       ,[commencement_date]
                       ,[expiry_date]
                       ,[transaction_date]
                       ,[accounting_period_date]
                       ,fx_period_date
                       ,sum_insured_total_100Percent
                       ,sum_insured_100Percent
                       ,sum_insured_net_fac_100Percent
                       ,sum_insured_fac_out_100Percent
                       ,gross_written_premium_100Percent
                       ,premium_net_fac_100Percent
                       ,premium_ri_out_100Percent
                       ,sum_insured_total
                       ,sum_insured
                       ,sum_insured_fac_out
                       ,sum_insured_net_fac
                       ,gross_written_premium
                       ,premium_ri_out
                       ,premium_net_fac
                       ,location_currency
                       ,[underwriting_year]
                       ,[awac_percentage]
                       ,[policy_system])
            SELECT raw_location_movement_key
                       ,[RiskID]
	                     ,[LocationID]
	                     ,[EML_block_code]
	                     ,[horizon_reference_number]
                       ,[assured_name]
                       ,[policy_number]
                       ,[policy_type_code]
                       ,[assumed_or_direct_flag]
                       ,latitude
                       ,longitude
                       ,[endorsement_effective_date]
                       ,[commencement_date]
                       ,[expiry_date]
                       ,[transaction_date]
                       ,[accounting_period_date]
                       ,fx_period_date
                       ,sum_insured_total_100Percent
                       ,sum_insured_100Percent
                       ,sum_insured_net_fac_100Percent
                       ,sum_insured_fac_out_100Percent
                       ,gross_written_premium_100Percent
                       ,premium_net_fac_100Percent
                       ,premium_ri_out_100Percent
                       ,sum_insured_total
                       ,sum_insured
                       ,sum_insured_fac_out
                       ,sum_insured_net_fac
                       ,gross_written_premium
                       ,premium_ri_out
                       ,premium_net_fac
                       ,location_currency
                       ,[underwriting_year]
                       ,[awac_percentage]
                       ,[policy_system]
            FROM #hongkong_treaty
            WHERE booked_flag  = 1
                       
		/*Gather info for etl_controller*/
			
            SELECT  @v_rows_processed = ROWCOUNT_BIG()

            SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id									
							

            COMMIT TRANSACTION 

        END TRY

        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Loading dbo.hongkong_treaty between '
                + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
                        
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
	

