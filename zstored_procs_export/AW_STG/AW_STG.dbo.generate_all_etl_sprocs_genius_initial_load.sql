-- Database: AW_STG
-- Schema: dbo
-- Procedure: generate_all_etl_sprocs_genius_initial_load


     
CREATE PROCEDURE [dbo].[generate_all_etl_sprocs_genius_initial_load]
    (
      @ps_source_system VARCHAR(50) = 'genius' ,
      @ps_table_name VARCHAR(128) = NULL
    )
AS 
    BEGIN     
      
        SET NOCOUNT ON     
      
      
		 --DECLARE @ps_source_system VARCHAR(50) = 'genius'       
        DECLARE @vs_src_table_name VARCHAR(128) ,
            @vs_stg_table_name VARCHAR(128) ,
            @vs_trg_table_name VARCHAR(128)     
        --SELECT * FROM etl.dbo.genius_only
        DECLARE cursor_tables CURSOR
        FOR
            SELECT DISTINCT
                    @ps_source_system +'.'+ table_name AS target_table_name ,
                    real_source_table AS source_table_name ,
                    --trigger_source_table AS source_table_name ,
                    @ps_source_system + '.'+ table_name AS stage_table_name
            FROM    etl.dbo.src_table_metadata stm INNER JOIN etl.dbo.genius_only g ON stm.table_name = g.destination_table
            WHERE   source_system = @ps_source_system
                    AND table_name IN (
                    SELECT DISTINCT
                            table_name
                    FROM    etl.dbo.src_table_metadata
                    WHERE   is_primary_key = 1
                            AND ( table_name = ISNULL(@ps_table_name,
                                                      table_name) ) )
                    AND table_name NOT IN ( 'ZABCDF00_SettlementAccountDetail',
                                            'ZKELDF00', 'ZKFDDF00', 'ZKFEDF00',
                                            'ZKFUDF00_LossAnalysis3',
                                            'ZKFVDF00_LossAnalysis3Group',
                                            'ZKFWDF00_LossAnalysis4',
                                            'ZKFXDF00_LossAnalysis4Group',
                                            'ZNCYDF00_NameInvolvementType' )  
                                                      
    
        OPEN cursor_tables    
    
        FETCH NEXT     
  FROM cursor_tables     
  INTO @vs_trg_table_name, @vs_src_table_name, @vs_stg_table_name    
    
        WHILE ( @@FETCH_STATUS = 0 ) 
            BEGIN                
            
                --EXEC dbo.generate_etl_sproc_genius @p_source_table_name = @vs_src_table_name,
                --    @p_target_table_name = @vs_stg_table_name,
                --    @p_source_system = 'genius', @p_execute = 1         
    
                EXEC dbo.generate_etl_sproc_genius_initial_load @p_source_table_name = @vs_src_table_name,
                    @p_target_table_name = @vs_stg_table_name,
                    @p_source_system = 'genius', @p_execute = 1         
                   
                FETCH NEXT     
               
    FROM cursor_tables     
    INTO @vs_trg_table_name, @vs_src_table_name, @vs_stg_table_name    
                 
            END    
    
        CLOSE cursor_tables    
        DEALLOCATE cursor_tables    
    
    END    
