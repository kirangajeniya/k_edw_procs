-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		09/02/2015	 Edwin I		 Initial version.  
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all Lookup Inserts.
      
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_AORTA_LIMIT_MAP]      
		    (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[TIMESTAMP]
		           ,[LIMIT1]
		           ,[LIMIT2]
		           ,[LIMIT3]
		           ,[LIMIT4]
		           ,[LIMIT5]
		           ,[LIMIT6]
		           ,[LIMIT7]
		           ,[LIMIT8]
		           ,[LIMIT9]
		           ,[LIMIT10]
		           ,[LIMIT11]
		           ,[LIMIT12]
		           ,[LIMIT13]
		           ,[LIMIT14]
		           ,[LIMIT15]
		           ,[LIMIT16]
		           ,[LIMIT17]
		           ,[LIMIT18]
		           ,[LIMIT19]
		           ,[LIMIT20]
		           ,[LIMIT21]
		           ,[LIMIT22]
		           ,[LIMIT23]
		           ,[LIMIT24]
		           ,[LIMIT25]
		           ,[LIMIT26]
		           ,[LIMIT27]
		           ,[LIMIT28]
		           ,[LIMIT29]
		           ,[LIMIT30]
		           ,[LIMIT31]
		           ,[LIMIT32]
		           ,[LIMIT33]
		           ,[LIMIT34]
		           ,[LIMIT35]
		           ,[LIMIT36]
		           ,[LIMIT37]
		           ,[LIMIT38]
		           ,[LIMIT39]
		           ,[LIMIT40]
		           ,[LIMIT41]
		           ,[LIMIT42]
		           ,[LIMIT43]
		           ,[LIMIT44]
		           ,[LIMIT45]
		           ,[LIMIT46]
		           ,[LIMIT47]
		           ,[LIMIT48]
		           ,[LIMIT49]
		           ,[LIMIT50]
		           ,[LIMIT51]
		           ,[LIMIT52]
		           ,[LIMIT53]
		           ,[LIMIT54]
		           ,[LIMIT55]
		           ,[LIMIT56]
		           ,[LIMIT57]
		           ,[LIMIT58]
		           ,[LIMIT59]
		           ,[LIMIT60]
		           ,[DEDUCTIBLE1]
		           ,[DEDUCTIBLE2]
		           ,[DEDUCTIBLE3]
		           ,[DEDUCTIBLE4]
		           ,[DEDUCTIBLE5]
		           ,[DEDUCTIBLE6]
		           ,[DEDUCTIBLE7]
		           ,[DEDUCTIBLE8]
		           ,[DEDUCTIBLE9]
		           ,[DEDUCTIBLE10]
		           ,[DEDUCTIBLE11]
		           ,[DEDUCTIBLE12]
		           ,[DEDUCTIBLE13]
		           ,[DEDUCTIBLE14]
		           ,[DEDUCTIBLE15]
		           ,[DEDUCTIBLE16]
		           ,[DEDUCTIBLE17]
		           ,[DEDUCTIBLE18]
		           ,[DEDUCTIBLE19]
		           ,[DEDUCTIBLE20]
		           ,[DEDUCTIBLE21]
		           ,[DEDUCTIBLE22]
		           ,[DEDUCTIBLE23]
		           ,[DEDUCTIBLE24]
		           ,[DEDUCTIBLE25]
		           ,[DEDUCTIBLE26]
		           ,[DEDUCTIBLE27]
		           ,[DEDUCTIBLE28]
		           ,[DEDUCTIBLE29]
		           ,[DEDUCTIBLE30]
		           ,[DEDUCTIBLE31]
		           ,[DEDUCTIBLE32]
		           ,[DEDUCTIBLE33]
		           ,[DEDUCTIBLE34]
		           ,[DEDUCTIBLE35]
		           ,[ATTACHMENT1]
		           ,[ATTACHMENT2]
		           ,[ATTACHMENT3]
		           ,[ATTACHMENT4]
		           ,[ATTACHMENT5]
		           ,[ATTACHMENT6]
		           ,[ATTACHMENT7]
		           ,[ATTACHMENT8]
		           ,[ATTACHMENT9]
		           ,[ATTACHMENT10]
		           ,[ATTACHMENT11]
		           ,[ATTACHMENT12]
		           ,[ATTACHMENT13]
		           ,[ATTACHMENT14]
		           ,[ATTACHMENT15]
		           ,[ATTACHMENT16]
		           ,[ATTACHMENT17]
		           ,[ATTACHMENT18]
		           ,[ATTACHMENT19]
		           ,[ATTACHMENT20]
		           ,[LIMIT61]
		           ,[LIMIT62]
		           ,[LIMIT63]
		           ,[LIMIT64]
		           ,[LIMIT65]
		           ,[LIMIT66]
		           ,[LIMIT67]
		           ,[LIMIT68]
		           ,[LIMIT69]
		           ,[LIMIT70]
		           ,[LIMIT71]
		           ,[LIMIT72]
		           ,[LIMIT73]
		           ,[LIMIT74]
		           ,[LIMIT75]
		           ,[LIMIT76]
		           ,[LIMIT77]
		           ,[LIMIT78]
		           ,[LIMIT79]
		           ,[LIMIT80]
		           ,[LIMIT81]
		           ,[LIMIT82]
		           ,[LIMIT83]
		           ,[LIMIT84]
		           ,[LIMIT85]
		           ,[LIMIT86]
		           ,[LIMIT87]
		           ,[LIMIT88]
		           ,[LIMIT89]
		           ,[DEDUCTIBLE36]
		           ,[DEDUCTIBLE37]
		           ,[DEDUCTIBLE38]
		           ,[DEDUCTIBLE39]
		           ,[DEDUCTIBLE40]
		           ,[DEDUCTIBLE41]
		           ,[DEDUCTIBLE42]
		           ,[ATTACHMENT21]
		           ,[ATTACHMENT22]
		           ,[ATTACHMENT23]
		           ,[ATTACHMENT24]
		           ,[ATTACHMENT25]
		           ,[ATTACHMENT26]
		           ,[ATTACHMENT27]
		           ,[ATTACHMENT28]
		           ,[ATTACHMENT29]
		           ,[ATTACHMENT30]
		           ,[ATTACHMENT31]
		           ,[ATTACHMENT32]
		           ,[ATTACHMENT33]
		           ,[ATTACHMENT34]
		           ,[ATTACHMENT35]
		           ,[ATTACHMENT36]
		           ,[ATTACHMENT37]
		           ,[ATTACHMENT38]
		           ,[ATTACHMENT39]
		           ,[ATTACHMENT40]
		           ,[ATTACHMENT41]
		           ,[ATTACHMENT42]
		           ,[ATTACHMENT43]
		           ,[ATTACHMENT44]
		           ,[ATTACHMENT45]
		           ,[ATTACHMENT46]
		           ,[ATTACHMENT47]
		           ,[ATTACHMENT48]
		           ,[ATTACHMENT49]
		           ,[ATTACHMENT50]
		           ,[ATTACHMENT51]
		           ,[ATTACHMENT52]
		           ,[ATTACHMENT53]
		           ,[ATTACHMENT54]
		           ,[ATTACHMENT55]
		           ,[ATTACHMENT56]
		           ,[ATTACHMENT57]
		           ,[ATTACHMENT58]
		           ,[ATTACHMENT59]
		           ,[ATTACHMENT60]
		           ,[ATTACHMENT61]
		           ,[ATTACHMENT62]
		           ,[ATTACHMENT63]
		           ,[ATTACHMENT64]
		           ,[ATTACHMENT65]
		           ,[ATTACHMENT66]
		           ,[ATTACHMENT67]
		           ,[ATTACHMENT68]
		           ,[ATTACHMENT69]
		           ,[ATTACHMENT70]
			) 
		SELECT
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[SUBID]
		      , st.[TIMESTAMP]
		      , st.[LIMIT1]
		      , st.[LIMIT2]
		      , st.[LIMIT3]
		      , st.[LIMIT4]
		      , st.[LIMIT5]
		      , st.[LIMIT6]
		      , st.[LIMIT7]
		      , st.[LIMIT8]
		      , st.[LIMIT9]
		      , st.[LIMIT10]
		      , st.[LIMIT11]
		      , st.[LIMIT12]
		      , st.[LIMIT13]
		      , st.[LIMIT14]
		      , st.[LIMIT15]
		      , st.[LIMIT16]
		      , st.[LIMIT17]
		      , st.[LIMIT18]
		      , st.[LIMIT19]
		      , st.[LIMIT20]
		      , st.[LIMIT21]
		      , st.[LIMIT22]
		      , st.[LIMIT23]
		      , st.[LIMIT24]
		      , st.[LIMIT25]
		      , st.[LIMIT26]
		      , st.[LIMIT27]
		      , st.[LIMIT28]
		      , st.[LIMIT29]
		      , st.[LIMIT30]
		      , st.[LIMIT31]
		      , st.[LIMIT32]
		      , st.[LIMIT33]
		      , st.[LIMIT34]
		      , st.[LIMIT35]
		      , st.[LIMIT36]
		      , st.[LIMIT37]
		      , st.[LIMIT38]
		      , st.[LIMIT39]
		      , st.[LIMIT40]
		      , st.[LIMIT41]
		      , st.[LIMIT42]
		      , st.[LIMIT43]
		      , st.[LIMIT44]
		      , st.[LIMIT45]
		      , st.[LIMIT46]
		      , st.[LIMIT47]
		      , st.[LIMIT48]
		      , st.[LIMIT49]
		      , st.[LIMIT50]
		      , st.[LIMIT51]
		      , st.[LIMIT52]
		      , st.[LIMIT53]
		      , st.[LIMIT54]
		      , st.[LIMIT55]
		      , st.[LIMIT56]
		      , st.[LIMIT57]
		      , st.[LIMIT58]
		      , st.[LIMIT59]
		      , st.[LIMIT60]
		      , st.[DEDUCTIBLE1]
		      , st.[DEDUCTIBLE2]
		      , st.[DEDUCTIBLE3]
		      , st.[DEDUCTIBLE4]
		      , st.[DEDUCTIBLE5]
		      , st.[DEDUCTIBLE6]
		      , st.[DEDUCTIBLE7]
		      , st.[DEDUCTIBLE8]
		      , st.[DEDUCTIBLE9]
		      , st.[DEDUCTIBLE10]
		      , st.[DEDUCTIBLE11]
		      , st.[DEDUCTIBLE12]
		      , st.[DEDUCTIBLE13]
		      , st.[DEDUCTIBLE14]
		      , st.[DEDUCTIBLE15]
		      , st.[DEDUCTIBLE16]
		      , st.[DEDUCTIBLE17]
		      , st.[DEDUCTIBLE18]
		      , st.[DEDUCTIBLE19]
		      , st.[DEDUCTIBLE20]
		      , st.[DEDUCTIBLE21]
		      , st.[DEDUCTIBLE22]
		      , st.[DEDUCTIBLE23]
		      , st.[DEDUCTIBLE24]
		      , st.[DEDUCTIBLE25]
		      , st.[DEDUCTIBLE26]
		      , st.[DEDUCTIBLE27]
		      , st.[DEDUCTIBLE28]
		      , st.[DEDUCTIBLE29]
		      , st.[DEDUCTIBLE30]
		      , st.[DEDUCTIBLE31]
		      , st.[DEDUCTIBLE32]
		      , st.[DEDUCTIBLE33]
		      , st.[DEDUCTIBLE34]
		      , st.[DEDUCTIBLE35]
		      , st.[ATTACHMENT1]
		      , st.[ATTACHMENT2]
		      , st.[ATTACHMENT3]
		      , st.[ATTACHMENT4]
		      , st.[ATTACHMENT5]
		      , st.[ATTACHMENT6]
		      , st.[ATTACHMENT7]
		      , st.[ATTACHMENT8]
		      , st.[ATTACHMENT9]
		      , st.[ATTACHMENT10]
		      , st.[ATTACHMENT11]
		      , st.[ATTACHMENT12]
		      , st.[ATTACHMENT13]
		      , st.[ATTACHMENT14]
		      , st.[ATTACHMENT15]
		      , st.[ATTACHMENT16]
		      , st.[ATTACHMENT17]
		      , st.[ATTACHMENT18]
		      , st.[ATTACHMENT19]
		      , st.[ATTACHMENT20]
		      , st.[LIMIT61]
		      , st.[LIMIT62]
		      , st.[LIMIT63]
		      , st.[LIMIT64]
		      , st.[LIMIT65]
		      , st.[LIMIT66]
		      , st.[LIMIT67]
		      , st.[LIMIT68]
		      , st.[LIMIT69]
		      , st.[LIMIT70]
		      , st.[LIMIT71]
		      , st.[LIMIT72]
		      , st.[LIMIT73]
		      , st.[LIMIT74]
		      , st.[LIMIT75]
		      , st.[LIMIT76]
		      , st.[LIMIT77]
		      , st.[LIMIT78]
		      , st.[LIMIT79]
		      , st.[LIMIT80]
		      , st.[LIMIT81]
		      , st.[LIMIT82]
		      , st.[LIMIT83]
		      , st.[LIMIT84]
		      , st.[LIMIT85]
		      , st.[LIMIT86]
		      , st.[LIMIT87]
		      , st.[LIMIT88]
		      , st.[LIMIT89]
		      , st.[DEDUCTIBLE36]
		      , st.[DEDUCTIBLE37]
		      , st.[DEDUCTIBLE38]
		      , st.[DEDUCTIBLE39]
		      , st.[DEDUCTIBLE40]
		      , st.[DEDUCTIBLE41]
		      , st.[DEDUCTIBLE42]
		      , st.[ATTACHMENT21]
		      , st.[ATTACHMENT22]
		      , st.[ATTACHMENT23]
		      , st.[ATTACHMENT24]
		      , st.[ATTACHMENT25]
		      , st.[ATTACHMENT26]
		      , st.[ATTACHMENT27]
		      , st.[ATTACHMENT28]
		      , st.[ATTACHMENT29]
		      , st.[ATTACHMENT30]
		      , st.[ATTACHMENT31]
		      , st.[ATTACHMENT32]
		      , st.[ATTACHMENT33]
		      , st.[ATTACHMENT34]
		      , st.[ATTACHMENT35]
		      , st.[ATTACHMENT36]
		      , st.[ATTACHMENT37]
		      , st.[ATTACHMENT38]
		      , st.[ATTACHMENT39]
		      , st.[ATTACHMENT40]
		      , st.[ATTACHMENT41]
		      , st.[ATTACHMENT42]
		      , st.[ATTACHMENT43]
		      , st.[ATTACHMENT44]
		      , st.[ATTACHMENT45]
		      , st.[ATTACHMENT46]
		      , st.[ATTACHMENT47]
		      , st.[ATTACHMENT48]
		      , st.[ATTACHMENT49]
		      , st.[ATTACHMENT50]
		      , st.[ATTACHMENT51]
		      , st.[ATTACHMENT52]
		      , st.[ATTACHMENT53]
		      , st.[ATTACHMENT54]
		      , st.[ATTACHMENT55]
		      , st.[ATTACHMENT56]
		      , st.[ATTACHMENT57]
		      , st.[ATTACHMENT58]
		      , st.[ATTACHMENT59]
		      , st.[ATTACHMENT60]
		      , st.[ATTACHMENT61]
		      , st.[ATTACHMENT62]
		      , st.[ATTACHMENT63]
		      , st.[ATTACHMENT64]
		      , st.[ATTACHMENT65]
		      , st.[ATTACHMENT66]
		      , st.[ATTACHMENT67]
		      , st.[ATTACHMENT68]
		      , st.[ATTACHMENT69]
		      , st.[ATTACHMENT70]
		
		  FROM [AW_SRC].[darwin].[DW_POLICY_AORTA_LIMIT_MAP] as st 
		
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			--st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
			--		FROM  [AW_SRC].[darwin].[DW_POLICY_AORTA_LIMIT_MAP] y
			--		WHERE st.SUBID = y.SUBID 
			--	) AND
			att_plcy.PLCY_NBR IS NOT NULL ; 
		

		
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
     
