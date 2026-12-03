-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Load_SunGL_Currency



CREATE  Procedure [dbo].[usp_Load_SunGL_Currency] 
								
as				

Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0					  

  
--/**********************************************************************************
--**     Name:   [dbo].[usp_Load_SunGL_Currency] 
--**     Desc:    Inserts, Update  to the SUNGL.Currency Table 
--** 
--** ----------------------------------------------------------------------------------------
--** Use this procedure to Insert New and update existing including inactivating SUNGL Currency Rows from
--**  SRC_SUN_DB.dbo.SSRFCNV
--** ----------------------------------------------------------------------------------------  
--**   Tables:
--**	  SRC_SUN_DB.dbo.SSRFCNV    
--**
--**     Date:         Author:              Description:
--**     ----------    ------------         -------------------------------------
--**     03/29/2010   CJ				          Initial Version
--**
--**********************************************************************************/
 
-----------------------------------------  Insert\Update  -------------------------------------------------------
--  This is the normal Insert and update  
--  For deletes - the source system does Physical Deletes and we do Logical Deletes.
--  so check for any rows that exist in the target that do not exist in the source and then 
--  update Active Indicator to a 0 on the target to handle the delete 
--  The merge will not work because the row is already gone from the source so there is nothing to match on
--  Use an regular update to do the logical delete if the row exisits on the target but is not on the source  
------------------------------------------------------------------------------------------------------------------
 
	MERGE  SunGL.Currency as target 										-- target table
        USING (Select RTRIM(a.Code) as Code
						  , LTRIM(a.Name)  as Name
					from  SRC_SUN_DB.dbo.SSRFCNV  a 							-- source table
				    WHERE
				              Name <> ''
					    AND SUN_DB = 'FRG'
						AND LEFT(PERIOD,4) >= 2010
						
						and PERIOD = (Select Max(PERIOD) from SRC_SUN_DB.dbo.SSRFCNV c
												 where a.Code = c.Code
												 Group by c.code)
						) as Source 				
		on source.Code = target.CodeValue
		When Matched and (source.name <> target.[description]) then 
			  UPDATE SET  
						   [Description]  =  source.Name
						  ,[UpdateDate]  = getdate()
						  ,[ETLLoadID]    = 0			
		 WHEN NOT MATCHED THEN
						INSERT ([CodeValue],[Description],[Active],[EntryDate],[UpdateDate],[ETLLoadID])               
						VALUES (cast(CODE as varchar(10)), NAME,1, getdate(), Null, 0 );
         --OUTPUT $action; 
            
        
       		If @@Error <> 0 
               Begin 
		  		Set @ErrorMessage =  'Insert\Update Failed for table DM_DataStandard.SunGL.Currency from proc   [dbo].[usp_Load_SunGL_Currency]  '  
				Set @ErrorSeverity = 16
				Set @ErrorState = 1	
				RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
				end 							
	----------------------------------------------------  Delete ---------------------------------------------------------------								 
					
			UPDATE SunGL.Currency  
			Set  [Active] = 0 
				  ,[UpdateDate] = getdate()											--Deactivate the row 
				  ,[ETLLoadID]    = 0	
			Where CodeValue not in (Select 	Code 	
												from  SRC_SUN_DB.dbo.SSRFCNV  a 							-- source table
												Where Name <> ''
													AND SUN_DB = 'FRG'
													AND LEFT(PERIOD,4) >= 2010
													and Updated = (Select Max(updated) from SRC_SUN_DB.dbo.SSRFCNV c
																			 where a.Code = c.Code
																			 Group by c.code)
											 )									 

       		If @@Error <> 0 
               Begin 
		  		Set @ErrorMessage =  'Logical Delete Failed for table DM_DataStandard.SunGL.Currency from proc   [dbo].[usp_Load_SunGL_Currency]  '  
				Set @ErrorSeverity = 16
				Set @ErrorState = 1	
				RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
				end 				
-----------------------------------------------------------------------------------------------------------------------	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 


