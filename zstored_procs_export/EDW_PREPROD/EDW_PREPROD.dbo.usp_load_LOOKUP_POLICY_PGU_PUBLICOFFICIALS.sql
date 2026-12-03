-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_PGU_PUBLICOFFICIALS

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_PGU_PUBLICOFFICIALS
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_PGU_PUBLICOFFICIALS
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_PGU_PUBLICOFFICIALS Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/16/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_PUBLICOFFICIALS];		
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_PUBLICOFFICIALS]
		     (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[TRANSACTION_ID]
		           ,[USER_SESSION_ID]
		           ,[TIMESTAMP]
		           ,[POPULATION]
		           ,[PERCLAIMLIMIT]
		           ,[AGGREGATELIMIT]
		           ,[DEDUCTIBLE]
		           ,[EPLDEDUCTIBLE]
		           ,[PGUPROGRAMCODE]
		           ,[PENDINGLITIGATION]
		           ,[ILF]
		           ,[DEDUCTIBLEFACTOR]
		           ,[BASERATE]
		           ,[BASEPREMIUM]
		           ,[PERCAPITARATE]
		           ,[EXPOSURETYPE]
		           ,[GROSSREVENUES]
		           ,[MINPREMIUM]
		           ,[NO_FULLTIMEEMPLOYEES]
		           ,[NO_PARTTIMEEMPLOYEES]
		           ,[NO_SEASONALEMPLOYEES]
		           ,[NO_GENERALOFFICEEMPLOYEE]
		           ,[NO_POLICEEMPLOYEES]
		           ,[NO_FIRERESCUEEMPLOYEES]
		           ,[NO_ROADUTILITIESEMPLOYEES]
		           ,[NO_ATTORNEYS]
		           ,[NO_ARCHITECTS]
		           ,[NO_ENGINEERS]
		           ,[NO_ACCOUNTANTS]
		           ,[OTHEREMPLOYEES]
		           ,[RAWBASEPO]
		           ,[RAWBASESSD]
		           ,[POWONGFULACTLIMIT]
		           ,[AIRPORTRATE]
		           ,[AIRPORTCONTRACTFACTOR]
		           ,[FLIGHTPATTERNCHANGEFACTOR]
		           ,[AIRPORTPREMIUM]
		           ,[HOUSINGOFUNITS]
		           ,[HOUSINGCHARGE]
		           ,[HOUSINGLIMITFACTOR]
		           ,[HOUSINGINSPECTION]
		           ,[HOUSING4STORIES]
		           ,[HOUSINGPREMIUM]
		           ,[GASRESUSERS]
		           ,[GASRATE]
		           ,[GASOWNMAINTAINFACTOR]
		           ,[GASEMFMONITORFACTOR]
		           ,[GASBURIEDLINESFACTOR]
		           ,[GASPREMIUM]
		           ,[ELECTRICRESUSERS]
		           ,[ELECTRICRATE]
		           ,[ELECTRICOWNMAINTAINFACTOR]
		           ,[ELECTRICEMFMONITORFACTOR]
		           ,[ELECTRICBURIEDLINESFACTOR]
		           ,[ELECTRICPREMIUM]
		           ,[TRANSITPREMIUM]
		           ,[PORTPREMIUM]
		           ,[TOTALPOLBASEPREMIUM]
		           ,[EPWRONGFULACTLIMIT]
		           ,[PERINJ_PERCLAIMLIMIT]
		           ,[PERINJ_AGGREGATELIMIT]
		           ,[PERINJ_LIMITMOD]
		           ,[PERINJ_DEDUCTIBLE]
		           ,[PERINJ_DEDUCTIBLEMOD]
		           ,[PERINJ_RATE]
		           ,[PERINJ_AMOUNT]
		           ,[BACKWAGESPERCLAIMLIMIT]
		           ,[BACKWAGESAGGREGATELIMIT]
		           ,[BACKWAGESLIMITMOD]
		           ,[BACKWAGESDEDUCTIBLE]
		           ,[BACKWAGESDEDUCTIBLEMOD]
		           ,[BACKWAGESRATE]
		           ,[BACKWAGESAMOUNT]
		           ,[NONMONETARYPERCLAIMLIMIT]
		           ,[NONMONETARYAGGREGATELIMIT]
		           ,[NONMONETARYLIMITMOD]
		           ,[NONMONETARYDEDUCTIBLE]
		           ,[NONMONETARYDEDUCTIBLEMOD]
		           ,[NONMONETARYRATE]
		           ,[NONMONETARYAMOUNT]
		           ,[WATERSEWERMODIFIER]
		           ,[PRIORACTS]
		           ,[P_AND_E]
		           ,[VARIANCESMOD]
		           ,[METROMOD]
		           ,[INCREASEDAGGMOD]
		           ,[DEFINLIMITSMOD]
		           ,[DISCRIMINATIONMOD]
		           ,[EPLMOD]
		           ,[ABUSEMOD]
		           ,[ZONINGMOD]
		           ,[FINALREQMOD]
		           ,[RISKMGT]
		           ,[FINANCIAL]
		           ,[PECULIARITIES]
		           ,[LANDUSE]
		           ,[EMPLMT]
		           ,[EMPLMTFINALCREDITDEBITMOD]
		           ,[FINALMOD]
		           ,[POLEPLUNMODIFIEDPREMIUM]
		           ,[POLEPLMODIFIEDPREMIUM]
		           ,[EXTEPLUNMODIFIEDPREMIUM]
		           ,[EXTEPLMODIFIEDPREMIUM]
		           ,[TWO_MILLYRFCTR]
		           ,[TWO_MILLYRPREM]
		           ,[THREE_MILLYRFCTR]
		           ,[THREE_MILLYRPREM]
		           ,[FOUR_MILLYRFCTR]
		           ,[FOUR_MILLYRPREM]
		           ,[FIVE_MILLYRFCTR]
		           ,[FIVE_MILLYRPREM]
		           ,[FIVEHUNTEN_MILLYRFCTR]
		           ,[FIVEHUNTEN_MILLYRPREM]
		           ,[TERRORISM]
		           ,[PRORATAFACTOR]
		           ,[FINALPREMIUM]
		           ,[ENDORSEMENTS]
		           ,[EPL_PREMIUM]
		           ,[AUTO_RENEW_FLAG]
		           ,[NAME_OF_POOL]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[PGU_PUBLICOFFICIALS_SUBID] as SUBID
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[POPULATION]
		      , st.[PERCLAIMLIMIT]
		      , st.[AGGREGATELIMIT]
		      , st.[DEDUCTIBLE]
		      , st.[EPLDEDUCTIBLE]
		      , st.[PGUPROGRAMCODE]
		      , st.[PENDINGLITIGATION]
		      , st.[ILF]
		      , st.[DEDUCTIBLEFACTOR]
		      , st.[BASERATE]
		      , st.[BASEPREMIUM]
		      , st.[PERCAPITARATE]
		      , st.[EXPOSURETYPE]
		      , st.[GROSSREVENUES]
		      , st.[MINPREMIUM]
		      , st.[NO_FULLTIMEEMPLOYEES]
		      , st.[NO_PARTTIMEEMPLOYEES]
		      , st.[NO_SEASONALEMPLOYEES]
		      , st.[NO_GENERALOFFICEEMPLOYEE]
		      , st.[NO_POLICEEMPLOYEES]
		      , st.[NO_FIRERESCUEEMPLOYEES]
		      , st.[NO_ROADUTILITIESEMPLOYEES]
		      , st.[NO_ATTORNEYS]
		      , st.[NO_ARCHITECTS]
		      , st.[NO_ENGINEERS]
		      , st.[NO_ACCOUNTANTS]
		      , st.[OTHEREMPLOYEES]
		      , st.[RAWBASEPO]
		      , st.[RAWBASESSD]
		      , st.[POWONGFULACTLIMIT]
		      , st.[AIRPORTRATE]
		      , st.[AIRPORTCONTRACTFACTOR]
		      , st.[FLIGHTPATTERNCHANGEFACTOR]
		      , st.[AIRPORTPREMIUM]
		      , st.[HOUSINGOFUNITS]
		      , st.[HOUSINGCHARGE]
		      , st.[HOUSINGLIMITFACTOR]
		      , st.[HOUSINGINSPECTION]
		      , st.[HOUSING4STORIES]
		      , st.[HOUSINGPREMIUM]
		      , st.[GASRESUSERS]
		      , st.[GASRATE]
		      , st.[GASOWNMAINTAINFACTOR]
		      , st.[GASEMFMONITORFACTOR]
		      , st.[GASBURIEDLINESFACTOR]
		      , st.[GASPREMIUM]
		      , st.[ELECTRICRESUSERS]
		      , st.[ELECTRICRATE]
		      , st.[ELECTRICOWNMAINTAINFACTOR]
		      , st.[ELECTRICEMFMONITORFACTOR]
		      , st.[ELECTRICBURIEDLINESFACTOR]
		      , st.[ELECTRICPREMIUM]
		      , st.[TRANSITPREMIUM]
		      , st.[PORTPREMIUM]
		      , st.[TOTALPOLBASEPREMIUM]
		      , st.[EPWRONGFULACTLIMIT]
		      , st.[PERINJ_PERCLAIMLIMIT]
		      , st.[PERINJ_AGGREGATELIMIT]
		      , st.[PERINJ_LIMITMOD]
		      , st.[PERINJ_DEDUCTIBLE]
		      , st.[PERINJ_DEDUCTIBLEMOD]
		      , st.[PERINJ_RATE]
		      , st.[PERINJ_AMOUNT]
		      , st.[BACKWAGESPERCLAIMLIMIT]
		      , st.[BACKWAGESAGGREGATELIMIT]
		      , st.[BACKWAGESLIMITMOD]
		      , st.[BACKWAGESDEDUCTIBLE]
		      , st.[BACKWAGESDEDUCTIBLEMOD]
		      , st.[BACKWAGESRATE]
		      , st.[BACKWAGESAMOUNT]
		      , st.[NONMONETARYPERCLAIMLIMIT]
		      , st.[NONMONETARYAGGREGATELIMIT]
		      , st.[NONMONETARYLIMITMOD]
		      , st.[NONMONETARYDEDUCTIBLE]
		      , st.[NONMONETARYDEDUCTIBLEMOD]
		      , st.[NONMONETARYRATE]
		      , st.[NONMONETARYAMOUNT]
		      , st.[WATERSEWERMODIFIER]
		      , st.[PRIORACTS]
		      , st.[P_AND_E]
		      , st.[VARIANCESMOD]
		      , st.[METROMOD]
		      , st.[INCREASEDAGGMOD]
		      , st.[DEFINLIMITSMOD]
		      , st.[DISCRIMINATIONMOD]
		      , st.[EPLMOD]
		      , st.[ABUSEMOD]
		      , st.[ZONINGMOD]
		      , st.[FINALREQMOD]
		      , st.[RISKMGT]
		      , st.[FINANCIAL]
		      , st.[PECULIARITIES]
		      , st.[LANDUSE]
		      , st.[EMPLMT]
		      , st.[EMPLMTFINALCREDITDEBITMOD]
		      , st.[FINALMOD]
		      , st.[POLEPLUNMODIFIEDPREMIUM]
		      , st.[POLEPLMODIFIEDPREMIUM]
		      , st.[EXTEPLUNMODIFIEDPREMIUM]
		      , st.[EXTEPLMODIFIEDPREMIUM]
		      , st.[TWO_MILLYRFCTR]
		      , st.[TWO_MILLYRPREM]
		      , st.[THREE_MILLYRFCTR]
		      , st.[THREE_MILLYRPREM]
		      , st.[FOUR_MILLYRFCTR]
		      , st.[FOUR_MILLYRPREM]
		      , st.[FIVE_MILLYRFCTR]
		      , st.[FIVE_MILLYRPREM]
		      , st.[FIVEHUNTEN_MILLYRFCTR]
		      , st.[FIVEHUNTEN_MILLYRPREM]
		      , st.[TERRORISM]
		      , st.[PRORATAFACTOR]
		      , st.[FINALPREMIUM]
		      , st.[ENDORSEMENTS]
		      , st.[EPL_PREMIUM]
		      , st.[AUTO_RENEW_FLAG]
		      , st.[NAME_OF_POOL]
		
		FROM [AW_SRC].[darwin].[DW_POLICY_PGU_PUBLICOFFICIALS] as st
		
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.PGU_PUBLICOFFICIALS_SUBID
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
     
