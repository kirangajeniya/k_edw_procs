
CREATE VIEW rt.ZNN8DF00_AdditionalDetails
AS

/*****************************************************************************
**		Name:	rt.ZNN8DF00_AdditionalDetails.sql
**		Desc:	This script creates the rt.ZNN8DF00_AdditionalDetails view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		31/05/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 2337. INC0288704, CCB #6973.
******************************************************************************/
  SELECT 
       [N8NACD]
      ,[N8NUCD]
      ,[N8AT06]
      ,[N8AT04]
      ,[N8AT25]
      ,[N8AT26]
      ,[N8AT31]
      ,[N8AT27]
      ,[N8AT28]
      ,[N8AD70]
      ,[N8AT19]
      ,[N8AT20]
      ,[N8AT21]
      ,[N8AT22]
      ,[N8AT23]
      ,[N8AT24]
      ,[N8AT13]
      ,[N8AT14]
      ,[N8AT15]
      ,[N8AT16]
      ,[N8AT17]
      ,[N8AT18]
      ,[N8AT01]
      ,[N8AV14]
      ,[N8AT02]
      ,[N8AT03]
      ,[N8AT07]
      ,[N8AT08]
      ,[N8AD72]
      ,[N8AT09]
      ,[N8AT10]
      ,[N8AT11]
      ,[N8AT12]
      ,[N8NRGU]
      ,[N8AD71]
      ,[N8AV01]
      ,[N8AV02]
      ,[N8AT05]
      ,[N8AT32]
      ,[N8C1CD]
      ,[N8C2CD]
      ,[N8AT29]
      ,[N8AT30] FROM AW_SRC.genius.ZNN8DF00_AdditionalDetails (NOLOCK) WHERE deleted_from_source IS NULL

