-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_PML


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_PML
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_PML
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_PML.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
    **      2023-06-16  ststeedman         SD-104795 some currency 3-letter codes are wrong in the Construction section of GENIUS
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PML;
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_PML
                ( [PolicyNumber] ,
                  [PolicyCode] ,
                  [SectionDetailCode] ,
                  [Layer] ,
                  [Currency] ,
                  [FXRate] ,
                  [ProductCode] ,
                  [PMLAmount] ,
                  [PMLAmountUSD] ,
                  [PMLPercent] ,
                  [LowerPML] ,
                  [AWSignedPercent] ,
                  [PercentTSI] ,
                  [PercentPremium] ,
                  [AWTSI] ,
                  [AWPremium] ,
                  [PercentTSIUSD] ,
                  [PercentPremiumUSD] ,
                  [AWTSIUSD] ,
                  [AWPremiumUSD] ,

                  [PML100PercentOriginal] ,
                  [PML100PercentUSD] ,
                  PolicySource
	            )
                SELECT  MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
                        MAMANU + MAMASE PolicyCode ,
                        SFMANU + SFMASE + SFRKRS + SFSDSQ SectionDetailCode ,
                        zusf.SFSFTL COLLATE Latin1_General_CI_AI Layer ,
                        COALESCE(moc.ORIG_CURR_CD COLLATE Latin1_General_CI_AI, COOGCU) AS Currency,
                        COEAEA FXRate ,
                        MAMAPC ProductCode ,
                        SUM(CASE WHEN COCTCO = 'PML' THEN COCVLA
                                 ELSE 0
                            END) PMLAmount ,
                        SUM(CASE WHEN COCTCO = 'PML' THEN COCVLA * COEAEA
                                 ELSE 0
                            END) PMLAmountUSD ,
                        SUM(CASE WHEN COCTCO = 'PML' THEN COCVPR
                                 ELSE 0
                            END) PMLPercent ,
                        MAX(CASE WHEN COCTCO = 'PML' THEN COCV1F
                                 ELSE ''
                            END) LowerPML ,
                        SUM(CASE WHEN COCTCO = 'INFO' THEN COCVPR
                                 ELSE 0
                            END) AWSignedPercent ,
                        SUM(CASE WHEN COCTCO = 'INFO' THEN COCVLA
                                 ELSE 0
                            END) PercentTSI ,
                        SUM(CASE WHEN COCTCO = 'INFO' THEN COCVA1
                                 ELSE 0
                            END) PercentPremium ,
                        SUM(CASE WHEN COCTCO = 'PREM' THEN COCVLA
                                 ELSE 0
                            END) AWTSI ,
                        SUM(CASE WHEN COCTCO = 'PREM' THEN COCVA1
                                 ELSE 0
                            END) AWPremium ,
                        SUM(CASE WHEN COCTCO = 'INFO' THEN COCVLA
                                 ELSE 0
                            END) * COEAEA AS PercentTSIUSD ,
                        SUM(CASE WHEN COCTCO = 'INFO' THEN COCVA1
                                 ELSE 0
                            END) * COEAEA AS PercentPremiumUSD ,
                        SUM(CASE WHEN COCTCO = 'PREM' THEN COCVLA
                                 ELSE 0
                            END) * COEAEA AS AWTSIUSD ,
                        SUM(CASE WHEN COCTCO = 'PREM' THEN COCVA1
                                 ELSE 0
                            END) * COEAEA AS AWPremiumUSD ,
                        0 AS [PML100PercentOriginal] ,
                        0 AS [PML100PercentUSD] ,
                        'GENIUS' AS PolicySource
                FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SFMANU = MAMANU
                                                              AND SFMASE = MAMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON COMANU = SFMANU
                                                              AND COMASE = SFMASE
                                                              AND SFRKRS = CORKRS
                                                              AND SFSDSQ = COSDSQ
                        -- SD-104795 some currency 3-letter codes are wrong in the Construction section of GENIUS      
                        LEFT JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY AS moc ON moc.OLD_ORIG_CURR_CD = zuco.COOGCU COLLATE Latin1_General_CI_AI
                WHERE   1 = 1
                        AND SFSFTL <> 'POLICY INFORMATION'
		-- CEAR products only
                        AND MAMAPC IN ( 'CEAR', 'CEARSB' )
                GROUP BY MAPORF ,
                        MAMANU + MAMASE ,
                        SFMANU + SFMASE + SFRKRS + SFSDSQ ,
                        zusf.SFSFTL ,
                        COALESCE(moc.ORIG_CURR_CD COLLATE Latin1_General_CI_AI, COOGCU) ,
                        COEAEA ,
                        MAMAPC
		-- exclude 0
                HAVING  SUM(CASE WHEN COCTCO = 'PML' THEN COCVLA
                                 ELSE 0
                            END) <> 0
                ORDER BY 1 ,
                        2 ,
                        3;

--add Openbox data
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_PML
                ( [PolicyNumber] ,
                  [PolicyCode] ,
                  [SectionDetailCode] ,
                  [Layer] ,
                  [Currency] ,
                  [FXRate] ,
                  [ProductCode] ,
                  [PMLAmount] ,
                  [PMLAmountUSD] ,
                  [PMLPercent] ,
                  [LowerPML] ,
                  [AWSignedPercent] ,
                  [PercentTSI] ,
                  [PercentPremium] ,
                  [AWTSI] ,
                  [AWPremium] ,
                  [PercentTSIUSD] ,
                  [PercentPremiumUSD] ,
                  [AWTSIUSD] ,
                  [AWPremiumUSD] ,
                  [PML100PercentOriginal] ,
                  [PML100PercentUSD] ,
                  PolicySource
	            )

              --SELECT * FROM EDW_PREPROD.dbo.LOOKUP_PML WHERE SectionDetailCode = '67550400101002'

            SELECT PolicyNumber
            , pol.PLCY_CD AS PolicyCode
            , CAST(PolicySectionDetailCode AS CHAR(14)) AS SectionDetailCode
            , CAST(AssuredCompany AS CHAR(25)) AS Layer
            , CAST(OriginalCurrencyCode AS CHAR(3)) AS Currency
            , CASE WHEN OriginalCurrencyCode = 'USD' THEN 1.0 ELSE Written_Premium_Original / (CASE WHEN Written_Premium_USD = 0 THEN 1 ELSE Written_Premium_USD END) END AS FXRate
            , CAST(T2Code AS CHAR(6)) AS ProductCode
            , ISNULL(PolicyLimitOrig, 0.0) AS PMLAmount  -- part of
            , ISNULL(PolicyLimitUSD, 0.0) AS PMLAmountUSD
            , ISNULL((ISNULL(PolicyLimitOrig, 0.0) / (CASE WHEN TIVOrig = 0 THEN 1 ELSE TIVOrig END)), 0.0) AS PMLPercent
            , 'N' AS LowerPML  -- 'UNKNOWN'
            , signedlinepercent AS AWSignedPercent
            , ISNULL(TIVOrig, 0.0) AS PercentTSI
            , Written_Premium_Original_100Percent AS PercentPremium
            , ISNULL(TIVOrig, 0.0) AS AWTSI
            --, PolicyExposureOrig_Reporting, PolicyExposureUSD_Reporting  -- occ limits
            , Written_Premium_Original AS AWPremium  -- AW premium 100% orig (includes signed line calc)
            , ISNULL(TIVUSD, 0.0) AS PercentTSIUSD
            , Written_Premium_USD_100Percent AS PercentPremiumUSD
            , ISNULL(TIVUSD, 0.0) AS AWTSIUSD
            , Written_Premium_USD AS AWPremiumUSD  -- AW premium 100% usd
            , 0 AS [PML100PercentOriginal]
            , 0 AS [PML100PercentUSD]
            , 'OPENBOX' AS PolicySource
  from edw_preprod.dbo.lookup_lloyds_openbox obx
	LEFT join EDW_PREPROD.dbo.Att_PLCY_EDW pol
		ON obx.PolicyNumber = pol.PLCY_NBR
  WHERE T2Code IN ('CEAR', 'CEARSB') 
  AND Written_Premium_Original != 0
  AND PolicySectionDetailCode NOT IN (SELECT SectionDetailCode FROM EDW_PREPROD.dbo.LOOKUP_PML WHERE PolicySource = 'GENIUS' ) -- some Genius policies are in the OB table
  AND  POL.END_DATE ='9999-12-31 00:00:00.000'

  
  --SELECT * FROM edw_preprod.dbo.lookup_lloyds_openbox WHERE T2Code IN ('CEAR', 'CEARSB') AND PolicyNumber = 'P10433X15A'


    IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.#OBPolicyCodes') )
      DROP TABLE #OBPolicyCodes;

       SELECT pml.SectionDetailCode, MAX(mpd.MSTR_PLCY_CD) AS MSTR_PLCY_CD
       INTO #OBPolicyCodes
       FROM EDW_PREPROD.dbo.LOOKUP_PML pml
       JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
       ON pml.SectionDetailCode = mpd.MSTR_PLCY_CD_2
       WHERE pml.PolicySource = 'OPENBOX'
       GROUP BY pml.SectionDetailCode

       UPDATE EDW_PREPROD.dbo.LOOKUP_PML
       SET PML100PercentOriginal = AWTSI * (PMLPercent / 100.0),
           PML100PercentUSD = AWTSIUSD * (PMLPercent / 100.0)

       UPDATE pml
       SET PolicyCode = opc.MSTR_PLCY_CD
       FROM EDW_PREPROD.dbo.LOOKUP_PML pml
       JOIN #OBPolicyCodes opc
       ON pml.SectionDetailCode = opc.MSTR_PLCY_CD

		/*Gather info for etl_controller*/
			
        --SET @vn_rows_processed = ROWCOUNT_BIG()
        SELECT @vn_rows_processed = COUNT(*) FROM EDW_PREPROD.dbo.LOOKUP_PML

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
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

