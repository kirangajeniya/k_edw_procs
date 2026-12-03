-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_MAP_CLM_TRX_ASLOB



CREATE PROCEDURE [dbo].[usp_MAP_CLM_TRX_ASLOB]
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_MAP_CLM_TRX_ASLOB]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.dbo.MAP_CLM_TRX_ASLOB*
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **	  4Dec2012    Tom Quinn             Add update for non-US aslobs to set to 0
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                



-- creates mapping table for claims ASLOB
TRUNCATE TABLE EDW_Staging.dbo.MAP_CLM_TRX_ASLOB
TRUNCATE TABLE EDW_STAGING.dbo.MAP_CLM_TXN_ASLOB_ISSUES


INSERT  INTO EDW_Staging.dbo.MAP_CLM_TRX_ASLOB
        ( ClaimMasterReference 
         , ClaimTitle 
          ,TransactionDate 
          ,ClaimMasterCode 
          ,ClaimSectionCode 
          ,ClaimTransHdrCode 
          ,ClaimTransAmtCode 
          ,MasterNumber 
          ,MasterSequence 
          ,CoverageTypeCode 
          ,ASLOB 
          ,FBFBSS 
          ,FBFBSD 
          ,FBFBCV
        )
	SELECT     DISTINCT
        ZKFA.FAFAMR --AS ClaimMasterReference 
        , ZKFA.FAFATL --AS ClaimTitle 
        , ZKG0.G0F3TD --AS TransactionDate 
        , ZKFA.FAFANO --AS ClaimMasterCode 
        , ZKFB.FBFBCD --AS ClaimSectionCode
        , ZKG0.G0F3CD --AS ClaimTransHdrCode 
        , ZKG3.G3F8CD --AS ClaimTransAmtCode 
        , ZKFA.FAFANU --AS MasterNumber 
        , ZKFA.FAFASE --AS MasterSequence 
        , ZKFB.FBFBCT --AS CoverageTypeCode 
        , CASE WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
				THEN '194'	-- Commercial Auto
				
				 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'OCC' ) 
				 THEN '111' -- MedMal Occurence
				 
				 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'CM', 'OCR' ) 
				 THEN '112' -- MedMal Claims Made
				 
				 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'OCC' ) 
				 THEN '171' -- Other Liability Occurence
				 
				 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
				 THEN '172' -- Other Liability Claims Made
				 
				 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'OCC' ) 
				 THEN '181' -- Products Liability Occurence
				 
				 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
				 THEN '182' -- Products Liability Claims Made
				 
				 WHEN ZUCO.COCVN1 = '190' 
				 THEN '194' -- Other 
				 
				 ELSE ZUCO.COCVN1
				 END --AS ASLOB 
        , ZKFB.FBFBSS
        , ZKFB.FBFBSD 
        , ZKFB.FBFBCV
	FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA        
			INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
				ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
				ON ZKFB.FBFANO = ZKG0.G0FANO
					 AND ZKFB.FBFBCD = ZKG0.G0FBCD
			INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
				ON ZKG0.G0FANO = ZKG3.G3FANO
					 AND ZKG0.G0FBCD = ZKG3.G3FBCD
					 AND ZKG0.G0F3CD = ZKG3.G3F3CD
			INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
				ON ZKFA.FAFANU = ZUCO.COMANU
                     AND ZKFA.FAFASE = ZUCO.COMASE
                     AND ZKFB.FBFBCT = ZUCO.COCTCO
                     AND ZKFB.FBFBSS = ZUCO.CORKRS
                     AND ZKFB.FBFBSD = ZUCO.COSDSQ
                     AND ZKFB.FBFBCV = ZUCO.COCVSQ
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
				ON ZUCO.COMANU = ZUMA.MAMANU
					 AND ZUCO.COMASE = ZUMA.MAMASE
                     AND maporf NOT IN ( 'C007828/001',  'C007829/001', 'C008552/001' )
                   AND ZKFB.FBFBCV <> ''
                   AND COCVN1 <> '0'

INSERT  INTO EDW_Staging.dbo.MAP_CLM_TRX_ASLOB
        ( ClaimMasterReference ,
          ClaimTitle ,
          TransactionDate ,
          ClaimMasterCode ,
          ClaimSectionCode ,
          ClaimTransHdrCode ,
          ClaimTransAmtCode ,
          MasterNumber ,
          MasterSequence ,
          CoverageTypeCode ,
          ASLOB ,
          FBFBSS ,
          FBFBSD ,
          FBFBCV
        )
        SELECT     DISTINCT
                ZKFA.FAFAMR --AS ClaimMasterReference 
                , ZKFA.FAFATL --AS ClaimTitle 
                , ZKG0.G0F3TD --AS TransactionDate 
                , ZKFA.FAFANO --AS ClaimMasterCode 
                , ZKFB.FBFBCD --AS ClaimSectionCode 
                , ZKG0.G0F3CD --AS ClaimTransHdrCode 
                , ZKG3.G3F8CD --AS ClaimTransAmtCode 
                , ZKFA.FAFANU --AS MasterNumber 
                , ZKFA.FAFASE --AS MasterSequence 
                , ZKFB.FBFBCT --AS CoverageTypeCode 
                , CASE  WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
						THEN '194'	-- Commercial Auto
						
						WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'OCC' ) 
						THEN '111' -- MedMal Occurence
						 
						WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'CM', 'OCR' ) 
						THEN '112' -- MedMal Claims Made
						
						WHEN ZUCO.COCVN1 = '170'AND MAMNCD IN ( 'OCC' ) 
						THEN '171' -- Other Liability Occurence
						
						WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
						THEN '172' -- Other Liability Claims Made
						 
						WHEN ZUCO.COCVN1 = '180' AND MAMNCD IN ( 'OCC' ) 
						THEN '181' -- Products Liability Occurence
						
						WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
						THEN '182' -- Products Liability Claims Made
						
						WHEN ZUCO.COCVN1 = '190' 
						THEN '194' -- Other 
						
						ELSE ZUCO.COCVN1
						END --AS ASLOB 
                , ZKFB.FBFBSS 
                , ZKFB.FBFBSD 
                , ZKFB.FBFBCV

        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
					INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
						ON ZKFA.FAFANO = ZKFB.FBFANO
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
						ON ZKFB.FBFANO = ZKG0.G0FANO
                           AND ZKFB.FBFBCD = ZKG0.G0FBCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
						ON ZKG0.G0FANO = ZKG3.G3FANO
                          AND ZKG0.G0FBCD = ZKG3.G3FBCD
                          AND ZKG0.G0F3CD = ZKG3.G3F3CD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZKFA.FAFANU = ZUCO.COMANU
						  AND ZKFA.FAFASE = ZUCO.COMASE
						  AND ZKFB.FBFBSS = ZUCO.CORKRS
						  AND ZKFB.FBFBSD = ZUCO.COSDSQ
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZUCO.COMANU = ZUMA.MAMANU
                           AND ZUCO.COMASE = ZUMA.MAMASE
                           AND maporf NOT IN ('C007828/001','C007829/001', 'C008552/001' )
                           AND ZKFB.FBFBCV = ''
                           AND COCVN1 <> '0'

-- grabs records with issues (associated at section detail level rather than coverage level)
INSERT INTO [EDW_Staging].[dbo].[MAP_CLM_TXN_ASLOB_ISSUES]
           ([ClaimMasterReference]
           ,[ClaimTitle]
           ,[TransactionDate]
           ,[ClaimMasterCode]
           ,[ClaimSectionCode]
           ,[ClaimTransHdrCode]
           ,[ClaimTransAmtCode]
           ,[MasterNumber]
           ,[MasterSequence]
           ,[CoverageTypeCode]
           ,[ASLOB]
           ,[FBFBSS]
           ,[FBFBSD]
           ,[FBFBCV]
           ,[MACNCD]
           ,[COPRCO]
           ,[mamapc]
           ,[coctco])
	SELECT  ZKFA.FAFAMR --AS ClaimMasterReference 
			, ZKFA.FAFATL --AS ClaimTitle 
			, ZKG0.G0F3TD --AS TransactionDate 
			, ZKFA.FAFANO --AS ClaimMasterCode 
			, ZKFB.FBFBCD --AS ClaimSectionCode 
			, ZKG0.G0F3CD --AS ClaimTransHdrCode 
			, ZKG3.G3F8CD --AS ClaimTransAmtCode
			, ZKFA.FAFANU --AS MasterNumber 
			, ZKFA.FAFASE --AS MasterSequence 
			, ZKFB.FBFBCT --AS CoverageTypeCode 
			, ZUCO.COCVN1 --AS ASLOB 
			, ZKFB.FBFBSS 
			, ZKFB.FBFBSD 
			, ZKFB.FBFBCV 
			, ZUMA.MACNCD 
			, ZUCO.COPRCO 
			, mamapc 
			, zuco.coctco
	FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
				INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
					ON ZKFA.FAFANO = ZKFB.FBFANO
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
					ON ZKFB.FBFANO = ZKG0.G0FANO
					 AND ZKFB.FBFBCD = ZKG0.G0FBCD
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
					ON ZKG0.G0FANO = ZKG3.G3FANO
                      AND ZKG0.G0FBCD = ZKG3.G3FBCD
                      AND ZKG0.G0F3CD = ZKG3.G3F3CD
				INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					ON ZKFA.FAFANU = ZUMA.MAMANU
                        AND ZKFA.FAFASE = ZUMA.MAMASE
				LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
					ON ZKFA.FAFANU = ZUCO.COMANU
                      AND ZKFA.FAFASE = ZUCO.COMASE
                      AND ZKFB.FBFBCT = ZUCO.COCTCO
                      AND ZKFB.FBFBSS = ZUCO.CORKRS
                      AND ZKFB.FBFBSD = ZUCO.COSDSQ
                      AND ZKFB.FBFBCV = ZUCO.COCVSQ
		WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
				AND (ZUCO.COCVN1 IS NULL)


INSERT  INTO EDW_Staging.dbo.MAP_CLM_TRX_ASLOB
        ( ClaimMasterReference 
          , ClaimTitle
          , TransactionDate 
          , ClaimMasterCode 
          , ClaimSectionCode 
          , ClaimTransHdrCode 
          , ClaimTransAmtCode 
          , MasterNumber 
          , MasterSequence 
          , CoverageTypeCode 
          , ASLOB 
          , FBFBSS 
          , FBFBSD 
          , FBFBCV
        )
        SELECT 
                ZKFA.FAFAMR --AS ClaimMasterReference 
                , ZKFA.FAFATL --AS ClaimTitle 
                , ZKG0.G0F3TD --AS TransactionDate 
                , ZKFA.FAFANO --AS ClaimMasterCode 
                , ZKFB.FBFBCD --AS ClaimSectionCode 
                , ZKG0.G0F3CD --AS ClaimTransHdrCode 
                , ZKG3.G3F8CD --AS ClaimTransAmtCode 
                , ZKFA.FAFANU --AS MasterNumber 
                , ZKFA.FAFASE --AS MasterSequence 
                , zuco.coctco --AS CoverageTypeCode 
                , CASE	WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
						THEN '194'	-- Commercial Auto
						
						 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'OCC' ) 
						 THEN '111' -- MedMal Occurence
						 
						 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'CM', 'OCR' ) 
						 THEN '112' -- MedMal Claims Made
						 
						 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'OCC' ) 
						 THEN '171' -- Other Liability Occurence
						 
						 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'CM', 'OCR' ) 
						 THEN '172' -- Other Liability Claims Made
						 
						 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'OCC' ) 
						 THEN '181' -- Products Liability Occurence
						 
						 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'CM', 'OCR' ) 
						 THEN '182' -- Products Liability Claims Made
						 
						 WHEN ZUCO.COCVN1 = '190' 
						 THEN '194' -- Other 
						 
						 ELSE ZUCO.COCVN1
						 END --AS ASLOB 
                , ZKFB.FBFBSS 
                , ZKFB.FBFBSD 
                , cocvsq --AS FBFBCV
        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
					INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
						ON ZKFA.FAFANO = ZKFB.FBFANO
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
						ON ZKFB.FBFANO = ZKG0.G0FANO
						   AND ZKFB.FBFBCD = ZKG0.G0FBCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
						ON ZKG0.G0FANO = ZKG3.G3FANO
						  AND ZKG0.G0FBCD = ZKG3.G3FBCD
						  AND ZKG0.G0F3CD = ZKG3.G3F3CD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZKFA.FAFANU = ZUMA.MAMANU
						  AND ZKFA.FAFASE = ZUMA.MAMASE
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZKFA.FAFANU = ZUCO.COMANU
						  AND ZKFA.FAFASE = ZUCO.COMASE
						  AND ZKFB.FBFBSS = ZUCO.CORKRS
						  AND ZKFB.FBFBSD = ZUCO.COSDSQ
        WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
                AND fafamr IN ( SELECT DISTINCT   claimmasterreference
										FROM    EDW_STAGING.dbo.MAP_CLM_TXN_ASLOB_ISSUES )
				AND ( COPRCO = 'CASGP'
					  AND COCTCO = 'OPLP'
					  OR COPRCO = 'CASGU'
					  AND COCTCO = 'OPLP'
					  OR COPRCO = 'CASHU'
					  AND COCTCO = 'PREM'
					  OR COPRCO = 'CASPU'
					  AND COCTCO = 'PREM'
					  OR COPRCO = 'CASPP'
					  AND COCTCO = 'PREM'
					)
					
		-- Final Fix on dodgy aslob codes
		-- Tom Quinn 4-Dec-2012
		UPDATE ctaslob
			SET ASLOB = '0'
		FROM 
			EDW_Staging.dbo.MAP_CLM_TRX_ASLOB ctaslob
		inner join 
			SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
		on 
			MAMANU = ctaslob.MasterNumber and MAMASE = ctaslob.MasterSequence
		inner join 
			EDW_Staging.dbo._USBranchMappings bm
		on 
			bm.Branch = MAMABN
        WHERE 
			bm.BranchGroup <> 'USA'

                                                                                                
                                /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END




