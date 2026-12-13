// SPDX-License-Identifier: GPL-2.0
/*
 * hello: the smallest useful kernel module.
 *
 *   sudo insmod hello.ko times=3   ->  "hello: loaded (1..3)" in dmesg
 *   sudo rmmod hello               ->  "hello: unloaded"
 */
#include <linux/init.h>
#include <linux/module.h>

static int times = 1;
module_param(times, int, 0444);	/* readable in /sys/module/hello/parameters/times */
MODULE_PARM_DESC(times, "How many times to say hello");

static int __init hello_init(void)
{
	for (int i = 0; i < times; i++)
		pr_info("hello: loaded (%d)\n", i + 1);
	return 0;		/* non-zero = loading fails */
}

static void __exit hello_exit(void)
{
	pr_info("hello: unloaded\n");
}

module_init(hello_init);
module_exit(hello_exit);

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Josip Herceg");
MODULE_DESCRIPTION("Hello world module");
