-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_CBE_UL



CREATE PROCEDURE [dbo].[usp_STG_CBE_UL]
AS


  /*****************************************************************************
            **   Name:  [dbo].[usp_STG_CBE_UL]
            **   Desc:     updates table
            **   Tables:   edw_staging.dbo.STG_CBE_UL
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

				TRUNCATE TABLE edw_staging.dbo.STG_CBE_UL

				INSERT INTO [EDW_Staging].[dbo].[STG_CBE_UL]
					   ([MasterPolicyNumber]
					   ,[UL_SECT_DETL_CD]
					   ,[UL_CD]
					   ,[ULCarrierCode]
					   ,[Limit]
					   ,[PerOcc]
					   ,[Attachment]
					   ,[CompletedOpsAgg]
					   ,[Premium]
					   ,[EffectiveDate]
					   ,[ExpiryDate]
					   ,[LimitPerLoc]
					   ,[DefenseInOut]
					   ,[GN]
					   ,[ULPolNum]
					   ,[Decription]
					   ,[RatePerMill]
					   ,[PolicyCurr]
					   ,[FF]
					   ,[PolicyForm]
					   ,[PartOf]
					   ,[AnnualAggregate]
					   ,[AggregateLimit]
					   ,[OtherAggregate]
					   ,[UL_Vers_Nbr]
					   ,[UL_Start_Date]
					   ,[UL_End_Date])
			SELECT  --CAELD.LDMANU as MasterNumber, 
					--CAELD.LDMASE as MasterSequence, 
					--CAELD.LDRKRS as SectionSequence, 
					--CAELD.LDSDSQ as SectionDetailSequence, 
					--CAELD.LDCVSQ as CoverageSequence, 
					--CAELD.LDDSQN as ULSequence, 
					ltrim(rtrim(ZUMA.MAPORF)) --as MasterPolicyNumber
					, ltrim(rtrim(CAELD.LDMANU + CAELD.LDMASE + CAELD.LDRKRS + CAELD.LDSDSQ)) --as UL_SECT_DETL_CD
					, ltrim(rtrim(CAELD.LDMANU + CAELD.LDMASE + CAELD.LDRKRS + CAELD.LDSDSQ + CAELD.LDDSQN)) --as UL_CD
					, ltrim(rtrim(CAELD.LDDCMP)) --as ULCarrierCode 
					, case when mamas4 like ('casp%') then CAELD.LDLYLT else 0 end --as Limit 
					, case when mamas4 not like ('casp%') then CAELD.LDLYLT else 0 end --as PerOcc 
					--CAELD.LDLLCY as LimitCurr, 
					, case when mamas4 not like ('casg%') then CAELD.LDATLT else 0 end --as Attachment 
					, case when mamas4 like ('casg%') then CAELD.LDATLT else 0 end --as CompletedOpsAgg 
					--CAELD.LDALCY as AttLimitCurr, 
					, CAELD.LDDPRM --as Premium 
					--CAELD.LDPMCY as PremCurr, 
					, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDFMDT), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDFMDT), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDFMDT), 2, 6))), 2) --as EffectiveDate 
					, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDTODT), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDTODT), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELD.LDTODT), 2, 6))), 2) --as ExpiryDate 
					--CAELD.LDDV1L as LimitPerLoc 
					, case CAELD.LDDV1V 
						when 'P' then 'Per Project'
						when 'L' then 'Per Location'
						when 'X' then 'N/A'
						when '' then 'Uncoded'
						END --as LimitPerLoc
					--CAELD.LDDV2L as Def, 
					, case CAELD.LDDV2V 
						when 'I' then 'In' 
						when 'O' then 'Out' 
						when '' then 'Uncoded' 
						end --as DefenseInOut 
						--CAELD.LDDV3L as GN
					, CAELD.LDDV3V --as GN 
					, CAELD.LDGPRE --as ULPolNum
					--CAELD.LDRECD as Descr
					, case 	when CAELD.LDRECD = 'LDR' then 'Lead Layer'
							when CAELD.LDRECD = 'INT' then 'Intervening Layers'
							when CAELD.LDRECD  = 'PRI' then 'Primary'
							when CAELD.LDRECD = 'SIR' then 'SIR'
							when CAELD.LDRECD = 'E01' then '1st Excess'
							when CAELD.LDRECD = 'E02' then '2nd Excess'
							when CAELD.LDRECD = 'E03' then '3rd Excess'
							when CAELD.LDRECD like 'E0%' then right(CAELD.LDRECD,1) + 'th Excess'
							when CAELD.LDRECD like 'E1%' then right(CAELD.LDRECD,2) + 'th Excess'
							when CAELD.LDRECD ='' then 'Uncoded'
							else CAELD.LDRECD 
							end --as Decription
						, CAELD.LDRTML --as RatePerMill
						, CAELD.LDCROL --as PolicyCurr 
						, CAELD.LDUSC1 --as FF 
						, CAELD.LDUST1 --as PolicyForm 
						, CAELD.LDUSA3 --as PartOf 
						, case when mamas4 like ('casp%') then CAELD.LDUSA1 else 0 end --as AnnualAggregate 
						, case when mamas4 not like ('casp%') then CAELD.LDUSA1 else 0 end --as AggregateLimit 
						, CAELD.LDUSA2 --as OtherAggregate
						, CAELV.LVVERS --as UL_Vers_Nbr 
						, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYSD), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYSD), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYSD), 2, 6))), 2) --as UL_Start_Date 
						, LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYED), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYED), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), CAELV.LVLYED), 2, 6))), 2) --as UL_End_Date
				FROM      SRC_GENIUS_DB.dbo.CAELDF00 CAELD 
							INNER JOIN SRC_GENIUS_DB.dbo.CAELVF00 CAELV 
									ON CAELD.LDMANU = CAELV.LVMANU 
										AND CAELD.LDMASE = CAELV.LVMASE 
										AND CAELD.LDRKRS = CAELV.LVRKRS 
										AND CAELD.LDSDSQ = CAELV.LVSDSQ
							inner join src_genius_db.dbo.zumadf00_master zuma
									on zuma.mamanu = caeld.ldmanu 
										and zuma.mamase=caeld.ldmase
										
										
										
			                                                                                                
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




