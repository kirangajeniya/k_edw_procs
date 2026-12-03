-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_policy_section_details_by_source


CREATE PROCEDURE [mapping].[usp_load_policy_section_details_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_policy_section_details
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			   Description:
	**		----------	------------	   ---------------------------------------
	**		MM/DD/YYYY	First Last		   Describe change or say initial verstion
	**
	**
	**		10/27/2016	Kevin Broderick	   Added clause to exclude PSD records with NULL 
	**									   policy section key to prevent load failure over 
	**									   October 2016 month end for this reason
	**		10/27/2016	Kevin Broderick	   Added clause to exclude PSD records with NULL 
	**									   policy section key to prevent load failure over 
	**									   October 2016 month end for this reason
    **		28/11/2024	Robert Mc Gonigle  SD-282508 Made policy_section_detail_key a sequence.
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT

    IF ( @v_work_to_do = 1 ) 
        BEGIN
	

            BEGIN TRY 

                BEGIN TRANSACTION 

                DECLARE @vn_max_key INT ,
                    @vn_source_key INT 
		
                SELECT  @vn_source_key = source_key
                FROM    INSIGHT..sources
                WHERE   source_name = @ps_source_name;

                SELECT  @vn_max_key = ISNULL(MAX(policy_section_detail_key), 0)
                FROM    mapping.policy_section_details;

		--need to use constants to create sequences, so use dynamic SQL to create the sequence with the start value we want
		DECLARE @sequence_start_value int;
		SET @sequence_start_value = @vn_max_key + 1;
		DECLARE @sequence_sql nvarchar(max);
		--SET @sequence_sql = N'CREATE SEQUENCE mapping.policy_section_details_sequence AS INT START WITH ' + cast(@sequence_start_value as nvarchar(20)) + ' INCREMENT BY 1;';
		SET @sequence_sql = N'ALTER SEQUENCE mapping.policy_section_details_sequence RESTART WITH ' + cast(@sequence_start_value as nvarchar(20)) + ';';
		EXEC SP_EXECUTESQL @sequence_sql;
                
                INSERT  INTO mapping.policy_section_details
                        ( policy_section_detail_key ,
                          --SectionCode ,
                          --SectionDetailCode ,
                          source_key ,
                          external_key ,
                          external_original_section_key ,
                          written_line_percentage ,
                          --signed_line_percentage ,
                          actual_signed_line_percentage ,
                          broker_order_percentage ,
                          deduction_percentage ,
                          signed_order_percentage ,
                          estimated_signed_line_percentage ,
                          section_premium ,
                         -- section_premium_100	 ,
                          section_premium_USD ,
                          section_premium_exchange_rate ,
                          lRegionKey ,
                          lTypeOfGeographicAreaKey ,
                          department_mapping_key ,
                          geo_location_mapping_key ,
                          currency_mapping_key ,
                          --section_status_key ,
                          PUC_mapping_key ,
                          product_mapping_key ,
                          line_of_business_mapping_key ,
                          risk_code_mapping_key ,
                          risk_split_percentage ,
                          policy_key ,
                          policy_mapping_key ,
                          policy_section_key ,
                          policy_section_detail_reference ,
                          policy_section_detail_name ,
                          policy_section_mapping_key ,
                          start_day_key ,
                          hash_value ,
                          insert_batch_key                     
                                
                        )
                        SELECT  policy_section_detail_key ,
                                --SectionCode ,
                                --SectionDetailCode ,
                                source_key ,
                                external_key ,
                                external_original_section_key ,
                                written_line_percentage ,
                                --signed_line_percentage ,
                                actual_signed_line_percentage ,
                                broker_order_percentage ,
                                deduction_percentage ,
                                signed_order_percentage ,
                                estimated_signed_line_percentage ,
                                section_premium ,
								--section_premium_100	 ,
                                section_premium_USD ,
                                section_premium_exchange_rate ,
                                lRegionKey ,
                                lTypeOfGeographicAreaKey ,
                                department_mapping_key ,
                                geo_location_mapping_key ,
                                currency_mapping_key ,
                                --section_status_key ,
                                PUC_mapping_key ,
                                product_mapping_key ,
                                line_of_business_mapping_key ,
                                risk_code_mapping_key ,
                                risk_split_percentage ,
                                policy_key ,
                                policy_mapping_key ,
                                policy_section_key ,
                                policy_section_detail_reference ,
                                policy_section_detail_name ,
                                policy_section_mapping_key ,
                                start_day_key ,
                                hash_value ,
                                insert_batch_key
                        FROM    ( 
MERGE mapping.policy_section_details CM
    USING 
        ( SELECT    policy_section_detail_key ,
                    --SectionCode ,
                    --SectionDetailCode ,
                    source_key ,
                    external_key ,
                    external_original_section_key ,
                    written_line_percentage ,
                    --signed_line_percentage ,
                    actual_signed_line_percentage ,
                    broker_order_percentage ,
                    deduction_percentage ,
                    signed_order_percentage ,
                    estimated_signed_line_percentage ,
                    section_premium ,
                    --section_premium_100	 ,
                    section_premium_USD ,
                    section_premium_exchange_rate ,
                    lRegionKey ,
                    lTypeOfGeographicAreaKey ,
                    department_mapping_key ,
                    geo_location_mapping_key ,
                    currency_mapping_key ,
                    --section_status_key ,
                    PUC_mapping_key ,
                    product_mapping_key ,
                    line_of_business_mapping_key ,
                    risk_code_mapping_key ,
                    risk_split_percentage ,
                    policy_key ,
                    policy_mapping_key ,
                    policy_section_key ,
                    policy_section_detail_reference ,
                    policy_section_detail_name ,
                    policy_section_mapping_key ,
                    hash_value
          FROM      AW_STG..policy_section_detail
          WHERE     source_system = @ps_source_name
		  AND		policy_section_key IS NOT NULL
        ) CS
    ON 
	
	( ISNULL(CM.external_original_section_key, CM.external_key) = ISNULL(CS.external_original_section_key,
                                                              CS.external_key)
      AND cm.risk_code_mapping_key = cs.risk_code_mapping_key
      AND cm.currency_mapping_key = cs.currency_mapping_key
	  AND cm.policy_key = cs.policy_key
      AND cm.source_key = cs.source_key
      AND cm.end_day_key IS NULL
    )
    WHEN NOT MATCHED 
        THEN  
INSERT  (
          policy_section_detail_key ,
          --SectionCode ,
          --SectionDetailCode ,
          source_key ,
          external_key ,
          external_original_section_key ,
          written_line_percentage ,
          --signed_line_percentage ,
          actual_signed_line_percentage ,
          broker_order_percentage ,
          deduction_percentage ,
          signed_order_percentage ,
          estimated_signed_line_percentage ,
          section_premium ,
          --section_premium_100	 ,
          section_premium_USD ,
          section_premium_exchange_rate ,
          lRegionKey ,
          lTypeOfGeographicAreaKey ,
          department_mapping_key ,
          geo_location_mapping_key ,
          currency_mapping_key ,
          --section_status_key ,
          PUC_mapping_key ,
          product_mapping_key ,
          line_of_business_mapping_key ,
          risk_code_mapping_key ,
          risk_split_percentage ,
          policy_key ,
          policy_mapping_key ,
          policy_section_key ,
          policy_section_detail_reference ,
          policy_section_detail_name ,
          policy_section_mapping_key ,
          start_day_key ,
          hash_value ,
          insert_batch_key
        ) VALUES
        ( --policy_section_detail_key + @vn_max_key ,
		  default, -- NEW SD-282508
          --CS.SectionCode ,
          --CS.SectionDetailCode ,
          CS.source_key ,
          CS.external_key ,
          CS.external_original_section_key ,
          CS.written_line_percentage ,
          --CS.signed_line_percentage ,
          CS.actual_signed_line_percentage ,
          CS.broker_order_percentage ,
          CS.deduction_percentage ,
          CS.signed_order_percentage ,
          CS.estimated_signed_line_percentage ,
          CS.section_premium ,
          --CS.section_premium_100 ,
          CS.section_premium_USD ,
          CS.section_premium_exchange_rate ,
          CS.lRegionKey ,
          CS.lTypeOfGeographicAreaKey ,
          CS.department_mapping_key ,
          CS.geo_location_mapping_key ,
          CS.currency_mapping_key ,
          --CS.section_status_key ,
          CS.PUC_mapping_key ,
          CS.product_mapping_key ,
          CS.line_of_business_mapping_key ,
          CS.risk_code_mapping_key ,
          CS.risk_split_percentage ,
          CS.policy_key ,
          CS.policy_mapping_key ,
          CS.policy_section_key ,
          CS.policy_section_detail_reference ,
          CS.policy_section_detail_name ,
          CS.policy_section_mapping_key ,
          etl.dbo.get_day_key(GETDATE()) ,
          CS.hash_value ,
          @v_batch_key 
        )
    WHEN MATCHED AND CM.end_day_key IS NULL
        AND (( CM.hash_value <> CS.hash_value )
		OR ( CM.hash_value = CS.hash_value
			AND CM.policy_section_mapping_key <> CS.policy_section_mapping_key))
        THEN 
  UPDATE  SET
            CM.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
            CM.modify_datetime = GETDATE() ,
            cm.modify_batch_key = @v_batch_key
    WHEN NOT MATCHED BY SOURCE AND CM.modify_datetime is NULL AND cm.source_key = @vn_source_key  
        THEN UPDATE
          SET       CM.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
                    CM.modify_datetime = GETDATE() ,
                    cm.modify_batch_key = @v_batch_key
    OUTPUT
        $Action Action_Out ,
        CS.source_key ,
        CS.external_key ,
        CS.external_original_section_key ,
        CS.written_line_percentage ,
          --CS.signed_line_percentage ,
        CS.actual_signed_line_percentage ,
        CS.broker_order_percentage ,
        CS.deduction_percentage ,
        CS.signed_order_percentage ,
        CS.estimated_signed_line_percentage ,
        CS.section_premium ,
          --CS.section_premium_100 ,
        CS.section_premium_USD ,
        CS.section_premium_exchange_rate ,
        CS.lRegionKey ,
        CS.lTypeOfGeographicAreaKey ,
        CS.department_mapping_key ,
        CS.geo_location_mapping_key ,
        CS.currency_mapping_key ,
         --CS.section_status_key ,
        CS.PUC_mapping_key ,
        CS.product_mapping_key ,
        CS.line_of_business_mapping_key ,
        CS.risk_code_mapping_key ,
        CS.risk_split_percentage ,
        CS.policy_key ,
        CS.policy_mapping_key ,
        CS.policy_section_key ,
        CS.policy_section_detail_reference ,
        CS.policy_section_detail_name ,
        CS.policy_section_mapping_key ,
        CS.hash_value ,
        @v_batch_key AS insert_batch_key ,
        INSERTED.policy_section_detail_key ,
        etl.dbo.get_day_key(GETDATE()) AS start_day_key 


) AS MERGE_OUT
                        WHERE   MERGE_OUT.Action_Out = 'UPDATE'
                                AND source_key IS NOT NULL; 
				
                       
						
		/*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = COUNT(*)
                FROM    INSIGHT.mapping.policy_section_details (NOLOCK)
                WHERE   insert_datetime >= @v_process_start_datetime
                        OR modify_datetime >= @v_process_start_datetime

                SET @v_last_processed_event_id = SCOPE_IDENTITY()
                SET @v_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                                 @v_max_event_id)
                                                

		/*Update etl_controller:*/
                       
                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name										
							
                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading mapping.policy_section_details between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name	
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
                EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                    @ps_group_name = NULL, @ps_batch_group_name = NULL,
                    @ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END


