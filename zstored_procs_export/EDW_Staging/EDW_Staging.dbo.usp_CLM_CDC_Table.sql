-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_CLM_CDC_Table


CREATE PROCEDURE [dbo].[usp_CLM_CDC_Table]
AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_CLM_CDC_Table]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.dbo.MAP_Claims_CDC*
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **    09/23/2013  Tom Quinn             Added conversion to varchar on clm_cd 
			**	  2018-12-09	Gray Eastaugh		Add check for any auth'd paid claim amounts in current report period and include in map_cdc_claim table
			**    2020-02-25	Satyamurthy N		Add logic to include Claims who RVW DT is not getting updated to EDW, and scope CDC based on Last Seen/Last Updated
			**	  2020-02-19	Colin Daley			EDW-4245: Update logic to check for any auth'd paid claim amounts in current report period 
			**	  2020-06-03	Gray Eastaugh		EDW-5266 Update to logic to pull current partition and future transactions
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

DECLARE @PartitionDate SMALLDATETIME
SELECT @PartitionDate=current_partition_date from EDW_PREPROD.dbo.partition_manager

TRUNCATE TABLE EDW_Staging.dbo.MAP_Claims_CDC
TRUNCATE TABLE edw_staging.dbo.MAP_CLM_CDC_CHECK_OSSTATUS_GNS
TRUNCATE TABLE edw_staging.dbo.MAP_CLM_CDC_CHECK_OSSTATUS_EDW   
    

DELETE  FROM src_genius_db.dbo.genzkfachg
WHERE   fafano IN ( SELECT  fafano
                    FROM    edw_staging.dbo.tmp_clm_dupes )



INSERT INTO [EDW_Staging].[dbo].[MAP_Claims_CDC]
           ([FAFANO])
	SELECT DISTINCT    T1.FAFANO
	FROM    
		( SELECT   DISTINCT        S1FANO AS FAFANO
          FROM      src_genius_db.dbo.ZKS1DF00_ClaimFinaliseReopenLog ZKS1
          WHERE     CONVERT(DATETIME, CASE WHEN LEN(S1DJD1) <> 7
                                           THEN '01/01/1900'
                                           ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), S1DJD1),
                                                              2, 6))), 4), 2)
                                                + '/'
                                                + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), S1DJD1),
                                                              2, 6))), 2)
                                                + '/20'
                                                + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), S1DJD1),
                                                              2, 6))), 2)
											END
												) >=  ( SELECT CONVERT(DATETIME,etlData)
                                                         FROM  EDW_STAGING.dbo._ETLControl
                                                         WHERE  etlKey = 'CDC_Date' )
          UNION ALL
          SELECT DISTINCT
                    fafano
          FROM      src_genius_db.dbo.genzkfachg cdc
          WHERE     cdc.collectiondate >=  ( SELECT CONVERT(DATETIME,etlData)
                                             FROM  EDW_STAGING.dbo._ETLControl
                                             WHERE   etlKey = 'CDC_Date'
                                                            )
	 ) T1
	 
-- Added by Gray 2018-12-09
-- Include any authorized paid claims for the current month so as not to miss any that have been
-- authorized outside of our CDC window.

INSERT INTO [EDW_Staging].[dbo].[MAP_Claims_CDC]
           ([FAFANO])
	SELECT FAFANO 
	FROM    
		( 
		SELECT   DISTINCT T7FANO AS FAFANO
				  FROM      
					-- 2020-02-19: EDW-4245
					src_genius_db.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
					LEFT OUTER JOIN src_genius_db.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
						ON ZKG3.G3FANO = ZKT7.T7FANO 
							AND ZKG3.G3FBCD = ZKT7.T7FBCD  
							AND ZKG3.G3F3CD = ZKT7.T7F3CD
					INNER JOIN src_genius_db.dbo.ZKT8DF00_User ZKT8 
						ON ZKT7.T7T8ID = ZKT8.T8T8ID 
					RIGHT OUTER JOIN src_genius_db.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
						ON ZKG3.G3FANO = ZKG0.G0FANO
						   AND ZKG3.G3FBCD = ZKG0.G0FBCD
						   AND ZKG3.G3F3CD = ZKG0.G0F3CD
					-- reserve auth joins
					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKLGDF00 lgc
						ON lgc.LGFANO = ZKG0.G0FANO 
							AND lgc.LGFBCD = ZKG0.G0FBCD 
							AND lgc.LGF3CD = ZKG0.G0F3CD
				  WHERE    /*Auth Date*/
		  					CONVERT(DATETIME,
							-- 2020-02-19: EDW-4245
					 		CASE WHEN ZKG3.G3G3PO = '0' -- outstanding / reserves
								THEN 
								CASE WHEN lgc.LGDTDT IS NULL -- date from claims transaction header log - This records the date and time on which the claim transaction was created
								THEN '01/01/1900'
								ELSE
								LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 4), 2) + '/'
												+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2) + '/20'
												+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2)
								END 
								ELSE -- ZKG3.G3G3PO = '1'; payments
								CASE WHEN ZKT7.T7DJD1 IS NULL -- date from Claim Authorization Entries file
										THEN '01/01/1900'
										ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 4), 2) + '/'
												+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2) + '/20'
												+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2)
										END END )
								>=  ( SELECT DATEADD(m, DATEDIFF(m, 0, CONVERT(DATETIME,etlData)), 0) 
																 FROM  EDW_STAGING.dbo._ETLControl
																 WHERE  etlKey = 'CDC_Date' )
					-- Ensure reporting period is this month
					AND 			CAST(CASE WHEN ZKG0.G0F3RP = '0' 
										 THEN '01/01/1900'
										 ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
											+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
										 END AS SMALLDATETIME) >=		@PartitionDate		
					) AuthPaidThisReportingMonth
	WHERE 
		AuthPaidThisReportingMonth.FAFANO NOT IN (SELECT DISTINCT FAFANO FROM EDW_Staging.dbo.MAP_Claims_CDC)
--	End change 2018-12-09

	 

       

INSERT INTO [EDW_Staging].[dbo].[MAP_CLM_CDC_CHECK_OSSTATUS_GNS]
           ([clm_cd]
           ,[clm_mstr_ref]
           ,[CLM_TXN_HDR]
           ,[CLM_TXN_AMT]
           ,[OS_STATUS_CD])
	
	SELECT DISTINCT  FAFANO --AS clm_cd 
					, fafamr COLLATE database_default --AS clm_mstr_ref 
					, G3F3CD --AS CLM_TXN_HDR 
					, G3F8CD --AS CLM_TXN_AMT 
					, ZKG0.G0G0P2 --AS OS_STATUS_CD
			FROM    SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
						INNER JOIN SRC_GENIUS_DB.dbo.ZKT8DF00_User ZKT8 
							ON ZKT7.T7T8ID = ZKT8.T8T8ID
						RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
							ON ZKT7.T7FANO = ZKG3.G3FANO
                               AND ZKT7.T7FBCD = ZKG3.G3FBCD
                               AND ZKT7.T7F3CD = ZKG3.G3F3CD
						RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
							ON ZKG3.G3FANO = ZKG0.G0FANO
                               AND ZKG3.G3FBCD = ZKG0.G0FBCD
                               AND ZKG3.G3F3CD = ZKG0.G0F3CD
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON ZKG0.G0FANO = ZKFB.FBFANO
                               AND ZKG0.G0FBCD = ZKFB.FBFBCD
						INNER JOIN SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa 
							ON FAFANO = G0FANO



INSERT INTO [EDW_Staging].[dbo].[MAP_CLM_CDC_CHECK_OSSTATUS_EDW]
           ([clm_cd]
           ,[clm_mstr_ref]
           ,[CLM_TXN_HDR]
           ,[CLM_TXN_AMT]
           ,[OS_STATUS_CD])

	SELECT DISTINCT		clm_cd 
						, clm_mstr_ref 
						, clm.CLM_TXN_HDR 
						, clm.CLM_TXN_AMT 
						, OS_STATUS_CD
		FROM    EDW_PREPROD.dbo.tds_claim clm
					INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW map 
						ON clm.CLAIM_SECTION = map.BE_ID
					INNER JOIN edw_preprod.dbo.MAP_AUTH_STATUS AUTH 
						ON clm.AUTHORISATION_STATUS = auth.be_id
                            AND auth.end_date = '12/31/9999'
					INNER JOIN edw_preprod.dbo.MAP_GGN_OUTSTANDING_PAYME GG_TYPE 
						ON clm.GGN_OUTSTANDING_TYPE = gg_type.be_id
                           AND gg_type.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.MAP_OS_STATUS OS_STAT 
						ON clm.OS_STATUS = OS_STAT.BE_ID
                           AND os_stat.end_date = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.MAP_OUTSTANDING_PAYMENT OUT_PAY 
						ON clm.OUTSTANDING_PAYMENT = out_pay.be_id
                          AND out_pay.end_date = '12/31/9999'
		WHERE   clm.Direct_Master_Policy NOT LIKE 'D%'
		
		

INSERT INTO [EDW_Staging].[dbo].[MAP_Claims_CDC]
           ([FAFANO])
        SELECT DISTINCT  gns.clm_cd
        FROM    edw_staging.dbo.MAP_CLM_CDC_CHECK_OSSTATUS_GNS gns
					LEFT OUTER JOIN edw_staging.dbo.MAP_CLM_CDC_CHECK_OSSTATUS_EDW edw 
						ON convert(varchar(15),gns.clm_cd) = convert(varchar(15),edw.clm_cd)
                           AND gns.CLM_TXN_HDR = edw.CLM_TXN_HDR
                           AND gns.CLM_TXN_AMT = edw.CLM_TXN_AMT
                           AND gns.OS_STATUS_CD COLLATE database_default = edw.OS_STATUS_CD
        WHERE   (edw.OS_STATUS_CD IS NULL)
                AND (gns.clm_cd NOT IN ( 
										SELECT  fafano
                                        FROM    EDW_Staging.dbo.MAP_Claims_CDC 
                                        )
                      )



/*********************************************************************************
Claims Updated/Seen within the CDC window
**********************************************************************************/
DECLARE @cdc_date DATETIME = (SELECT CONVERT(DATETIME,etlData) FROM  EDW_STAGING.dbo._ETLControl WHERE  etlKey = 'CDC_Date')

INSERT INTO [EDW_Staging].[dbo].[MAP_Claims_CDC]
           ([FAFANO])

SELECT      DISTINCT
            ZKFA.FAFANO
			--,EDW_Staging.dbo.udfOconv(ZKFA.FAFALS),EDW_Staging.dbo.udfOconv(ZKFA.FAFADU)
FROM        SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
WHERE		(EDW_Staging.dbo.udfOconv(ZKFA.FAFALS) > @cdc_date
			OR
			EDW_Staging.dbo.udfOconv(ZKFA.FAFADU) > @cdc_date
			)
			AND NOT EXISTS (SELECT 1 FROM [EDW_Staging].[dbo].[MAP_Claims_CDC] cdc WHERE cdc.FAFANO = ZKFA.FAFANO);

/*********************************************************************************
Claims whose Next Review date has not been correctly picked in EDW (rare to happen)
**********************************************************************************/
INSERT INTO [EDW_Staging].[dbo].[MAP_Claims_CDC]
           ([FAFANO])
SELECT      DISTINCT
            ZKFA.FAFANO
FROM        SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
            INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.CLM_MSTR_REF = ZKFA.FAFAMR COLLATE DATABASE_DEFAULT
WHERE		mce.CLAIM_SOURCE = 'GENIUS'
            AND mce.HNDL_BRNCH_CD IN ('SNGLYD','HNGKAST','SINGPO','SINGAST','HNGKNG')
            AND EDW_Staging.dbo.udfOconv(FAFARN) != CONVERT(VARCHAR(10),mce.NEXT_RVW_DT,101)
			AND NOT EXISTS (SELECT 1 FROM [EDW_Staging].[dbo].[MAP_Claims_CDC] cdc WHERE cdc.FAFANO = ZKFA.FAFANO);


                                                                                                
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




