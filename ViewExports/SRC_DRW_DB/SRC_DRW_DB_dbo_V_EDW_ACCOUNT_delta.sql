
 /**************************************************************************************************
  **        Name:  dbo.V_EDW_ACCOUNT_delta
  **        Desc:	
  **
  **        Date:       Author:            Description:
  **        ----------	-----------------  ---------------------------------------
  **        ?           ?                  Initial version.
  **      27-Jun-2016 Tom Pickrell         Update view to include data from the V_EDW_ACCOUNT_FULL_WITH_CDC_C5 table
  **************************************************************************************************/
  
CREATE VIEW dbo.V_EDW_ACCOUNT_delta
AS
SELECT [ACCID]
      ,[ACCNAME]
      ,[ACCLEGALNAME]
      ,[ACCADDRESS1]
      ,[ACCADDRESS2]
      ,[ACCCITY]
      ,[ACCSTATE]
      ,[ACCZIP]
      ,[ACCZIP4]
      ,[ACCPHONE]
      ,[ACCFAX]
      ,[ACCEMAIL]
      ,[ACCNFP]
      ,[ACCNAICS]
      ,[ACCNAICS_CODE]
      ,[ACCDANDBNUMBER]
      ,[ACCEIN]
      ,[ACCTICKER]
      ,[ACCDATEINC]
      ,[LASTUPDATEDATE]
      ,[ACCCOUNTRY]
	  ,[ACC_CREATED_DATE]
  FROM [AW_SRC].[darwin].[V_EDW_ACCOUNT]
  UNION ALL
  SELECT [ACCID]
      ,[ACCNAME]
      ,[ACCLEGALNAME]
      ,[ACCADDRESS1]
      ,[ACCADDRESS2]
      ,[ACCCITY]
      ,[ACCSTATE]
      ,[ACCZIP]
      ,[ACCZIP4]
      ,[ACCPHONE]
      ,[ACCFAX]
      ,[ACCEMAIL]
      ,[ACCNFP]
      ,[ACCNAICS]
      ,[ACCNAICS_CODE]
      ,[ACCDANDBNUMBER]
      ,[ACCEIN]
      ,[ACCTICKER]
      ,[ACCDATEINC]
      ,[LASTUPDATEDATE]
      ,[ACCCOUNTRY]
	  ,[ACC_CREATED_DATE]
  FROM [SRC_DRW_DB].[dbo].[V_EDW_ACCOUNT_FULL_WITH_CDC_C5]
  where [LASTUPDATEDATE] >= DATEADD(day,DATEDIFF(day,0,GETDATE())-4,0)

