
CREATE VIEW rt.ICRUREP_INCASRevenueCode
AS

/*****************************************************************************
**		Name:	rt.ICRUREP_INCASRevenueCode.sql
**		Desc:	This script creates the rt.ICRUREP_INCASRevenueCode view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		31/05/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 2337. INC0288704, CCB #6973.
******************************************************************************/
  SELECT 
       [IADOSQ]
      ,[IRDB01]
      ,[IRDB02]
      ,[IRDB03]
      ,[IRDB04]
      ,[IRDB06]
      ,[IARVCD]
      ,[IARZFG]
      ,[IAAMCD]
      ,[IAAMDS]
      ,[IAAMSD]
      ,[IAPRFG]
      ,[IACMFG]
      ,[IRDB07]
      ,[IADOSG]
      ,[IAOLNM]
      ,[IARCFD]
      ,[IAXDFG]
      ,[IARVFG]
      ,[IACMTY]
      ,[IAXDTY]
      ,[IAEXFG] FROM AW_SRC.genius.ICRUREP_INCASRevenueCode (NOLOCK) WHERE deleted_from_source IS NULL

