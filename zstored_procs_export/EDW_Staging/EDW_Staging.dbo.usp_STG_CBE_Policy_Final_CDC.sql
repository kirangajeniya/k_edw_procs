-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_CBE_Policy_Final_CDC


CREATE PROCEDURE dbo.usp_STG_CBE_Policy_Final_CDC
AS 

  /*****************************************************************************
            **   Name:  [dbo].[usp_STG_CBE_Policy_Final_CDC]
            **   Desc:     updates table
            **   Tables:   EDW_STAGING.dbo.MAP_POLICY_FINAL_CDC_STAGE/EDW_STAGING.dbo.STG_CBE_POLICY
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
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
                                
                     

				TRUNCATE  table EDW_STAGING.dbo.MAP_POLICY_FINAL_CDC_STAGE



				DECLARE @ATTPol TABLE 
				(plcy_cd VARCHAR (255)COLLATE SQL_Latin1_General_CP1_CI_AS PRIMARY KEY)

				INSERT @ATTPol (plcy_cd)
					SELECT distinct plcy_cd 
					from edw_preprod.dbo.att_plcy

				DECLARE @ZUME TABLE
				(MasterNumber CHAR(6)
				, MasterSequence CHAR(3)
				,MasterEndorsementNumberZume CHAR(3)
				,NumSeq CHAR(9)PRIMARY KEY)

				INSERT INTO @ZUME
					SELECT     ZUME.MEMANU AS MasterNumber
								, ZUME.MEMASE AS MasterSequence
								, MAX(ZUME.MEEDNO) AS MasterEndorsementNumber
								,rtrim(ZUME.MEMANU+ZUME.MEMASE)AS NumSeq
					FROM         SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME 
					GROUP BY ZUME.MEMANU
							, ZUME.MEMASE
								
				INSERT INTO EDW_STAGING.dbo.MAP_POLICY_FINAL_CDC_STAGE
				(
				MasterNumber 
				,MasterSequence 
				,PolicyCode
				,PolicyEndorsementNumber
				, MasterEndorsementNumberZUMA 
				, PolicyStatusCode 
				, PolicyRecordTypeCode
				, PolicyInternalStatusCode 
				, AUTH_CD
				, NewRenewalCode
				)

					Select  distinct
					MasterNumber 
					,MasterSequence 
					,MasterNumber+MasterSequence --as PolicyCode,
					,MasterEndorsementNumberZUME --as PolicyEndorsementNumber
					,MasterEndorsementNumberZUMA 
					,PolicyStatusCode 
					,PolicyRecordTypeCode 
					,PolicyInternalStatusCode
					,AUTH_CD
					,NewRenewalFlag --as NewRenewalCode
					FROM (
							SELECT DISTINCT MasterNumber
											,MasterSequence
											,NumSeq
											,MasterEndorsementNumberZUME
											, ZUMA.MAMAEO AS MasterEndorsementNumberZUMA
										, ZUMA.MASSCD AS PolicyStatusCode
										, ZUMA.MAMAI1 AS PolicyRecordTypeCode
										, ZUMA.MAMAI2 AS PolicyInternalStatusCode
										, ZUMA.MAMAAU as AUTH_CD
										, ZUMA.MAMANR as NewRenewalFlag
								FROM @ZUME Z	
									INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 	 ON Z.MasterNumber=ZUMA.MAMANU
									AND Z.MasterSequence=ZUMA.MAMASE
								WHERE Z.NumSeq NOT IN (SELECT plcy_cd FROM @ATTPol)
						
						
						
								UNION ALL

								SELECT Distinct    ZUME.MEMANU AS MasterNumber, ZUME.MEMASE AS MasterSequence, ZUME.MEMANU +ZUME.MEMASE , MAX(ZUME.MEEDNO) AS MasterEndorsementNumberZUME, 
													  ZUMA.MAMAEO AS MasterEndorsementNumberZUMA, ZUMA.MASSCD AS PolicyStatusCode, ZUMA.MAMAI1 AS PolicyRecordTypeCode, 
													  ZUMA.MAMAI2 AS PolicyInternalStatusCode, ZUMA.MAMAAU as AUTH_CD, ZUMA.MAMANR as NewRenewalFlag

								FROM         SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME INNER JOIN
													  SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZUME.MEMANU = ZUMA.MAMANU AND ZUME.MEMASE = ZUMA.MAMASE INNER JOIN
													  SRC_GENIUS_DB.dbo.ZWE9DF00 ZWE9 ON ZUME.MEMANU + ZUME.MEMASE = ZWE9.E9EDFK
								WHERE     (ZWE9.E9EDFN = 'POLICY') AND (CONVERT(datetime, SUBSTRING(CONVERT(varchar(7), ZWE9.E9EDDT), 4, 2) + '/' + RIGHT(CONVERT(varchar(7), 
													  ZWE9.E9EDDT), 2) + '/20' + SUBSTRING(CONVERT(varchar(7), ZWE9.E9EDDT), 2, 2)) >= CONVERT(datetime,
														  (SELECT     etlData
															FROM          EDW_STAGING.dbo._ETLControl
															WHERE      etlKey = 'CDC_Date')))
								GROUP BY ZUME.MEMANU, ZUME.MEMASE, ZUMA.MASSCD, ZUMA.MAMAI1, ZUMA.MAMAI2, ZUMA.MAMAEO,ZUMA.MAMAAU, ZUMA.MAMANR 		
										
								)tmp		
				


				update EDW_STAGING.dbo.STG_CBE_POLICY
				set PolicyStatusCode = fin.PolicyStatusCode
					, PolicyRecordTypeCode = fin.PolicyRecordTypeCode
					, PolicyInternalStatusCode = fin.PolicyInternalStatusCode 
					, AUTH_CD = fin.AUTH_CD
					--, NewRenewalCode = fin.NewRenewalCode  -- RMG commented this update out as it was setting the flag incorrectly. EDW-3546
				from EDW_STAGING.dbo.STG_CBE_POLICY pol
						inner join EDW_STAGING.dbo.MAP_POLICY_FINAL_CDC_STAGE fin
							on 	pol.PolicyCode = fin.PolicyCode 
								 AND pol.PolicyEndorsementNumber = fin.PolicyEndorsementNumber 
								 
								 
                                                                                                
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





