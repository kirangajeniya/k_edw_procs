-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_PGU_POLICE

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_PGU_POLICE
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_PGU_POLICE
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_PGU_POLICE Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/15/2015	 Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
      
***************************************************************************************************************************************/
     	
         SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
     	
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_POLICE];

		INSERT INTO  [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_POLICE]
		    (	
			[PLCY_NBR]
			   ,[SUBID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[POPULATION]
			   ,[OCCURRENCEORCLAIMSMADE]
			   ,[PERPERSONLIMIT]
			   ,[OCCURRENCELIMIT]
			   ,[AGGLIMIT]
			   ,[DEDUCTIBLE]
			   ,[PRIORPENDINGLITIGATIONDATE]
			   ,[MINIMUMPREMIUM]
			   ,[CLASSIFAPERSONNEL]
			   ,[CLASSIFAMANUALRATE]
			   ,[CLASSIFABASERATE]
			   ,[CLASSIFAPREMIUM]
			   ,[CLASSIFAGNRLRULES]
			   ,[CLASSIFASCHEDULEMOD]
			   ,[CLASSIFAFINALRATE]
			   ,[CLASSIFBPERSONNEL]
			   ,[CLASSIFBMANUALRATE]
			   ,[CLASSIFBBASERATE]
			   ,[CLASSIFBPREMIUM]
			   ,[CLASSIFBGNRLRULES]
			   ,[CLASSIFBSCHEDULEMOD]
			   ,[CLASSIFBFINALRATE]
			   ,[CLASSIFCPERSONNEL]
			   ,[CLASSIFCMANUALRATE]
			   ,[CLASSIFCBASERATE]
			   ,[CLASSIFCPREMIUM]
			   ,[CLASSIFCGNRLRULES]
			   ,[CLASSIFCSCHEDULEMOD]
			   ,[CLASSIFCFINALRATE]
			   ,[CLASSIFDPERSONNEL]
			   ,[CLASSIFDMANUALRATE]
			   ,[CLASSIFDBASERATE]
			   ,[CLASSIFDPREMIUM]
			   ,[CLASSIFDGNRLRULES]
			   ,[CLASSIFDSCHEDULEMOD]
			   ,[CLASSIFDFINALRATE]
			   ,[MODIFEDPREMIUM]
			   ,[TYPEOFJURISDICATIONDESC]
			   ,[TYPEOFJURISDICATIONFCTR]
			   ,[GEOGRLOCDESC]
			   ,[GEOGRLOCFCTR]
			   ,[SEASONALPOPCHNGDESC]
			   ,[SEASONALPOPCHANGEFCTR]
			   ,[MOONLIGHTINGDESC]
			   ,[MOONLIGHTINGFCTR]
			   ,[P_AND_ECOVERAGEDESC]
			   ,[P_AND_ECOVERAGEFCTR]
			   ,[ACCREDITATIONDESC]
			   ,[ACCREDITATIONFCTR]
			   ,[JAILHLDGCELLSDESC]
			   ,[JAILHLDGCELLSFCTR]
			   ,[AGGLIMITDESC]
			   ,[AGGLIMITFCTR]
			   ,[DEDUCTIBLEFCTR]
			   ,[GNRLRULESMOD]
			   ,[ESTBLWRTNP_AND_PSJUSTIF]
			   ,[ESTBLWRTNP_AND_PSFCTR]
			   ,[EMPSELECTIONJUSTIF]
			   ,[EMPSELECTIONFCTR]
			   ,[CLAIMSUWJDGMTJUSTIF]
			   ,[CLAIMSUWJDGMTFCTR]
			   ,[TRAININGJUSTIF]
			   ,[TRAININGFCTR]
			   ,[JAILOPERATIONSJUSTIF]
			   ,[JAILOPERATIONSFCTR]
			   ,[CONTIOFINSRNCJUSTIF]
			   ,[CONTIOFINSRNCFCTR]
			   ,[SCHEDULEMOD]
			   ,[MANUALPREMIUM]
			   ,[MODIFIEDPREMIUM]
			   ,[TWOMILLAYERFCTR]
			   ,[TWOMILLAYERPREM]
			   ,[THREEMILLAYERFCTR]
			   ,[THREEMILLAYERPREM]
			   ,[FOURMILLAYERFCTR]
			   ,[FOURMILLAYERPREM]
			   ,[FIVEMILLAYERFCTR]
			   ,[FIVEMILLAYERPREM]
			   ,[TERRORISM]
			   ,[PRORATAFCTR]
			   ,[FINALPREMIUM]
			   ,[ENDORSEMENTS]
			   ,[LOD_LIMIT1]
			   ,[LOD_LIMIT2]
			   ,[LOD_DEDUCTIBLE]
			   ,[LOD_PREMIUM]
			   ,[AUTO_RENEW_FLAG]
			   ,[NAME_OF_POOL]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[PGU_POLICE_SUBID] as SUBID
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[TIMESTAMP]
			, st.[POPULATION]
			, st.[OCCURRENCEORCLAIMSMADE]
			, st.[PERPERSONLIMIT]
			, st.[OCCURRENCELIMIT]
			, st.[AGGLIMIT]
			, st.[DEDUCTIBLE]
			, st.[PRIORPENDINGLITIGATIONDATE]
			, st.[MINIMUMPREMIUM]
			, st.[CLASSIFAPERSONNEL]
			, st.[CLASSIFAMANUALRATE]
			, st.[CLASSIFABASERATE]
			, st.[CLASSIFAPREMIUM]
			, st.[CLASSIFAGNRLRULES]
			, st.[CLASSIFASCHEDULEMOD]
			, st.[CLASSIFAFINALRATE]
			, st.[CLASSIFBPERSONNEL]
			, st.[CLASSIFBMANUALRATE]
			, st.[CLASSIFBBASERATE]
			, st.[CLASSIFBPREMIUM]
			, st.[CLASSIFBGNRLRULES]
			, st.[CLASSIFBSCHEDULEMOD]
			, st.[CLASSIFBFINALRATE]
			, st.[CLASSIFCPERSONNEL]
			, st.[CLASSIFCMANUALRATE]
			, st.[CLASSIFCBASERATE]
			, st.[CLASSIFCPREMIUM]
			, st.[CLASSIFCGNRLRULES]
			, st.[CLASSIFCSCHEDULEMOD]
			, st.[CLASSIFCFINALRATE]
			, st.[CLASSIFDPERSONNEL]
			, st.[CLASSIFDMANUALRATE]
			, st.[CLASSIFDBASERATE]
			, st.[CLASSIFDPREMIUM]
			, st.[CLASSIFDGNRLRULES]
			, st.[CLASSIFDSCHEDULEMOD]
			, st.[CLASSIFDFINALRATE]
			, st.[MODIFEDPREMIUM]
			, st.[TYPEOFJURISDICATIONDESC]
			, st.[TYPEOFJURISDICATIONFCTR]
			, st.[GEOGRLOCDESC]
			, st.[GEOGRLOCFCTR]
			, st.[SEASONALPOPCHNGDESC]
			, st.[SEASONALPOPCHANGEFCTR]
			, st.[MOONLIGHTINGDESC]
			, st.[MOONLIGHTINGFCTR]
			, st.[P_AND_ECOVERAGEDESC]
			, st.[P_AND_ECOVERAGEFCTR]
			, st.[ACCREDITATIONDESC]
			, st.[ACCREDITATIONFCTR]
			, st.[JAILHLDGCELLSDESC]
			, st.[JAILHLDGCELLSFCTR]
			, st.[AGGLIMITDESC]
			, st.[AGGLIMITFCTR]
			, st.[DEDUCTIBLEFCTR]
			, st.[GNRLRULESMOD]
			, st.[ESTBLWRTNP_AND_PSJUSTIF]
			, st.[ESTBLWRTNP_AND_PSFCTR]
			, st.[EMPSELECTIONJUSTIF]
			, st.[EMPSELECTIONFCTR]
			, st.[CLAIMSUWJDGMTJUSTIF]
			, st.[CLAIMSUWJDGMTFCTR]
			, st.[TRAININGJUSTIF]
			, st.[TRAININGFCTR]
			, st.[JAILOPERATIONSJUSTIF]
			, st.[JAILOPERATIONSFCTR]
			, st.[CONTIOFINSRNCJUSTIF]
			, st.[CONTIOFINSRNCFCTR]
			, st.[SCHEDULEMOD]
			, st.[MANUALPREMIUM]
			, st.[MODIFIEDPREMIUM]
			, st.[TWOMILLAYERFCTR]
			, st.[TWOMILLAYERPREM]
			, st.[THREEMILLAYERFCTR]
			, st.[THREEMILLAYERPREM]
			, st.[FOURMILLAYERFCTR]
			, st.[FOURMILLAYERPREM]
			, st.[FIVEMILLAYERFCTR]
			, st.[FIVEMILLAYERPREM]
			, st.[TERRORISM]
			, st.[PRORATAFCTR]
			, st.[FINALPREMIUM]
			, st.[ENDORSEMENTS]
			, st.[LOD_LIMIT1]
			, st.[LOD_LIMIT2]
			, st.[LOD_DEDUCTIBLE]
			, st.[LOD_PREMIUM]
			, st.[AUTO_RENEW_FLAG]
			, st.[NAME_OF_POOL]

		FROM [AW_SRC].[darwin].[DW_POLICY_PGU_POLICE] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.PGU_POLICE_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE att_plcy.PLCY_NBR IS NOT NULL ;  


		
     		/*Gather info for etl_controller*/
     			
             SET @vn_rows_processed = ROWCOUNT_BIG()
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
     
