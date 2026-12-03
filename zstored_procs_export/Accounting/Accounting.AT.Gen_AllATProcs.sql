-- Database: Accounting
-- Schema: AT
-- Procedure: Gen_AllATProcs




 CREATE   PROC [at].[Gen_AllATProcs]
AS
BEGIN 
 
   
   DECLARE @id INT 
   
    SET NOCOUNT ON
   
   -- Create a cursor to loop through the user tables
    DECLARE c_tables CURSOR
    FOR
        SELECT  id
        FROM    at.AccountingTreatmentbasis
        WHERE   new =1
    
    OPEN c_tables
    FETCH NEXT FROM c_tables
   INTO @id
    WHILE @@FETCH_STATUS = 0 
        BEGIN
      SELECT  @id 
	    EXEC [at].[GENERATE_ETL_SPROC_AT] @id

		UPDATE      at.AccountingTreatmentbasis SET new = 0
        WHERE   new =1 AND id = @id 
   FETCH NEXT FROM c_tables
       INTO @id
   end
    CLOSE c_tables
    DEALLOCATE c_tables
	 
END