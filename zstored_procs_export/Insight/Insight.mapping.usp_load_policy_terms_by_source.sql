-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_policy_terms_by_source


CREATE PROC mapping.usp_load_policy_terms_by_source 
    (
      @ps_source_name VARCHAR(10)
    )
AS 
    BEGIN
		SET NOCOUNT ON    	
        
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
        @v_object_name VARCHAR(50),
		@v_work_to_do bit = 0,
		@v_batch_key int 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

	EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name, @ps_batch_key = @v_batch_key OUTPUT

	IF (@v_work_to_do = 1)
	BEGIN
		
		DECLARE @vn_max_key INT ,
            @vn_source_key INT 

        SELECT  @vn_source_key = source_key
        FROM    INSIGHT..sources
        WHERE   source_name = @ps_source_name ;

        SELECT  @vn_max_key = ISNULL(MAX(policy_term_mapping_key), 0)
        FROM    mapping.policy_terms ; 

      
        MERGE mapping.policy_terms CM
            USING 
                ( SELECT    policy_term_mapping_key ,
                            source_key ,
                            external_key ,
                            policy_term_code ,
                            policy_term_name ,
                            hash_value
                  FROM      AW_STG..policy_term
                  WHERE     source_key = @vn_source_key
                ) CS
            ON ( CM.policy_term_code = CS.policy_term_code
                 AND cm.source_key = cs.source_key
               )
            WHEN NOT MATCHED 
                THEN  
INSERT  (
          policy_term_mapping_key ,
          source_key ,
          external_key ,
          policy_term_code ,
          policy_term_name ,
          hash_value  ,
		  insert_batch_key
        )           VALUES
        ( policy_term_mapping_key + @vn_max_key ,
          CS.source_key ,
          cs.external_key ,
          CS.policy_term_code ,
          CS.policy_term_name ,
          hash_value, 
		  @v_batch_key
        )
            WHEN MATCHED AND ( CM.hash_value <> CS.hash_value )
                THEN 
  UPDATE            SET
            CM.policy_term_name = CS.policy_term_name ,
            CM.modify_datetime = GETDATE() ,
            CM.hash_value = CS.hash_value, CM.modify_batch_key = @v_batch_key;

    END
	END 
        
        