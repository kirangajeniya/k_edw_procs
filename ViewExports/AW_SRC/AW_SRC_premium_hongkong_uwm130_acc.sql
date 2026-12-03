
--SELECT TOP 10 * FROM premium_hongkong.uwm130_acc


CREATE VIEW premium_hongkong.uwm130_acc
AS

/*****************************************************************************
**		Name:	premium_hongkong.uwm130_acc.sql
**		Desc:	This script creates the premium_hongkong.uwm130_acc view.
**          This view contains uwm130 data from 2013 onwards and is used by
**          the accumulation procs.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**    07/05/2016  Robert Mc Gonigle  Initial version.
**                                   AccuRev 2512. INC0296568, CCB #7146.
******************************************************************************/
SELECT u130.policy
      ,u130.rencnt
      ,u130.endcnt
      ,u130.riskgp
      ,u130.riskno
      ,u130.itemno
      ,u130.i_text
      ,u130.uom1_v
      ,u130.uom2_v
      ,u130.uom3_v
      ,u130.uom4_v
      ,u130.uom1_c
      ,u130.dl1per
      ,u130.dl2per
      ,u130.dl3per
      ,u130.uom2_c
      ,u130.uom3_c
      ,u130.uom4_c
      ,u130.fptr01
      ,u130.bptr01
      ,u130.fptr02
      ,u130.bptr02
      ,u130.fptr03
      ,u130.bptr03
      ,u130.styp20
      ,u130.sval20
      ,u130.uom1_u
      ,u130.uom2_u
      ,u130.uom3_u
      ,u130.uom4_u
      ,u130.uom5_u
      ,u130.uom6_u
      ,u130.uom7_u
      ,u130.uom5_c
      ,u130.uom6_c
      ,u130.uom7_c
      ,u130.uom5_v
      ,u130.uom6_v
      ,u130.uom7_v
      ,u130.itmdel
      ,u130.fptr04
      ,u130.bptr04
      ,u130.fptr05
      ,u130.bptr05
      ,u130.emlor
      ,u130.insurd
      ,u130.ncbper
      ,u130.descry
      ,u130.number
      ,u130.[ncb%ae]
      ,u130.[ncb%]
      ,u130.ncbamtae
      ,u130.ncbamt
      ,u130.[prvncb%]
      ,u130.prvncbamt
      ,u130.prvuom1
      ,u130.uplif1
      ,u130.uplif2
      ,u130.uplif3
      ,u130.uplif4
      ,u130.uplif5
      ,u130.uplif6
      ,u130.uplif7
      ,u130.uom8_c
      ,u130.uom8_v
      ,u130.uom8_u
      ,u130.bptr06
      ,u130.fptr06
  FROM [AW_SRC].[premium_hongkong].[uwm100_delta] u100 (NOLOCK)
  JOIN [AW_SRC].[premium_hongkong].[uwm130_delta] u130 (NOLOCK)
  ON u100.policy = u130.policy
  AND u100.rencnt = u130.rencnt
  AND u100.endcnt = u130.endcnt
  WHERE u100.archived = 0
  AND u100.trndat >= '2013-01-01'
  AND u130.archived = 0

