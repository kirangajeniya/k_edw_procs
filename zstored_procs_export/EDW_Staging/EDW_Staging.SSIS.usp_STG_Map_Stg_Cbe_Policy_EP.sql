-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Map_Stg_Cbe_Policy_EP


CREATE PROCEDURE [SSIS].[usp_STG_Map_Stg_Cbe_Policy_EP]
AS 

	/*****************************************************************************

		 07/24/2009 rmotiani		Conversion SP for d:\ETL_Staging_Scripts\MAP_STG_CBE_Policy_EP.sql 
			12/27/12 rmm			proc template

	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

    BEGIN TRY 

        BEGIN TRANSACTION 
		


				TRUNCATE TABLE edw_staging.[dbo].[MAP_STG_CBE_Policy_EP]



				-- get policies
				SELECT  [PolicyCode] = MEMANU + MEMASE
					  , [PolicyName] = MEMATI
					  , [PolicyEndorsementNumber] = MEEDNO
					  , [PolicyReferenceID] = MEPORF
					  , [LastUpdatedDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MEMADE) ,
																			 2 , 6))) , 4) , 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MEMADE) ,
																			  2 , 6))) , 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MEMADE) ,
																			  2 , 6))) , 2)
					  , [NewRenewalCode] = RTRIM(MEMANR)
					  , [PolicyStatusCode] = RTRIM(MESSCD)
					  , SCKey = MEMANU + MEMASE + MEEDNO
				INTO    #tmpZUME
				FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME



					CREATE STATISTICS missing_stats_policycode on #tmpZUME (PolicyCode)
					CREATE STATISTICS missing_stats_SCKey on #tmpZUME (SCKey)
					CREATE STATISTICS missing_stats_PolicyName on #tmpZUME (PolicyName)
					CREATE STATISTICS missing_stats_PolicyEndorsementNumber on #tmpZUME (PolicyEndorsementNumber)
					CREATE STATISTICS missing_stats_LastUpdatedDate on #tmpZUME (LastUpdatedDate)
					CREATE STATISTICS missing_stats_NewRenewalCode on #tmpZUME (NewRenewalCode)
					CREATE STATISTICS missing_stats_PolicyStatusCode on #tmpZUME (PolicyStatusCode)
					CREATE STATISTICS missing_stats_PolicyReferenceID on #tmpZUME (PolicyReferenceID)		
										
				-- get policies
				SELECT 
				DISTINCT
						PolicyCode
					  , PolicyName
					  , PolicyEndorsementNumber
					  , PolicyReferenceID
					  , LastUpdatedDate
					  , NewRenewalCode
					  , PolicyStatusCode
				INTO    #MAP_STG_CBE_Policy_EP
				FROM    ( SELECT    PolicyCode
								  , PolicyName
								  , PolicyEndorsementNumber
								  , PolicyReferenceID
								  , LastUpdatedDate
								  , NewRenewalCode
								  , PolicyStatusCode
						  FROM      #tmpZUME
						  UNION ALL
						  SELECT    [PolicyCode] = MAMANU + MAMASE
								  , [PolicyName] = MAMATI
								  , [PolicyEndorsementNumber] = MAMAEO
								  , [PolicyReferenceID] = MAPORF
								  , [LastUpdatedDate] = LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MADTLU) ,
																			  2 , 6))) , 4) ,
															 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MADTLU) ,
																			  2 , 6))) , 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , MADTLU) ,
																			  2 , 6))) , 2)
								  , [NewRenewalCode] = RTRIM(MAMANR)
								  , [PolicyStatusCode] = RTRIM(MASSCD)
						  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
						  WHERE     ( ( MAMANU + MAMASE + MAMAEO ) NOT IN ( SELECT DISTINCT
																			  SCKey
																			FROM
																			  #tmpZUME ) )
						) T1


				

				SELECT  PolicyCode
					  , MAX(PolicyEndorsementNumber) AS PolicyEndorsementNumber
				INTO    #MAP_STG_CBE_Policy_EP_TMP
				FROM    #MAP_STG_CBE_Policy_EP
				GROUP BY PolicyCode





				INSERT  edw_staging.[dbo].[MAP_STG_CBE_Policy_EP]
						( PolicyCode
						, PolicyName
						, PolicyEndorsementNumber
						, PolicyReferenceID
						, LastUpdatedDate
						, NewRenewalCode
						, PolicyStatusCode
						)
						SELECT  PolicyCode
							  , PolicyName
							  , PolicyEndorsementNumber
							  , PolicyReferenceID
							  , LastUpdatedDate
							  , NewRenewalCode
							  , PolicyStatusCode
						FROM    #MAP_STG_CBE_Policy_EP
						WHERE   PolicyCode + PolicyEndorsementNumber IN (
								SELECT  PolicyCode + PolicyEndorsementNumber
								FROM    #MAP_STG_CBE_Policy_EP_TMP )



				UPDATE  EDW_STAGING.dbo.MAP_STG_CBE_Policy_EP
				SET     PolicyStatusCode = RTRIM(MAP_POLICY_ZUMA.PolicyStatus)
					  , NewRenewalCode = RTRIM(MAP_POLICY_ZUMA.NewRenewalCode)
				FROM    MAP_STG_CBE_Policy_EP
						INNER JOIN MAP_POLICY_ZUMA ON MAP_STG_CBE_Policy_EP.PolicyReferenceID = MAP_POLICY_ZUMA.PolicyNumber AND MAP_STG_CBE_Policy_EP.PolicyEndorsementNumber = MAP_POLICY_ZUMA.EndorsementNumber
				WHERE   RTRIM(MAP_POLICY_ZUMA.PolicyStatus) <> ''


 
						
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

