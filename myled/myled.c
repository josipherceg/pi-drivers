// SPDX-License-Identifier: GPL-2.0
/*
 * myled: a character device (misc device) at /dev/myled.
 *
 *   echo 1 > /dev/myled   ->  state = on   ("myled: on" in dmesg)
 *   echo 0 > /dev/myled   ->  state = off
 *   cat /dev/myled        ->  prints the current state: 1 or 0
 *
 * No real LED yet: the next step is to switch a GPIO pin in myled_write().
 */
#include <linux/fs.h>
#include <linux/miscdevice.h>
#include <linux/module.h>
#include <linux/uaccess.h>

static bool led_on;

static ssize_t myled_write(struct file *f, const char __user *buf,
			   size_t len, loff_t *off)
{
	char c;

	if (len == 0)
		return 0;
	if (copy_from_user(&c, buf, 1))	/* user memory -> kernel memory */
		return -EFAULT;

	switch (c) {
	case '1':
		led_on = true;
		break;
	case '0':
		led_on = false;
		break;
	default:
		return -EINVAL;
	}

	pr_info("myled: %s\n", led_on ? "on" : "off");
	return len;			/* accept the whole write, e.g. "1\n" */
}

static ssize_t myled_read(struct file *f, char __user *buf,
			  size_t len, loff_t *off)
{
	char state[2] = { led_on ? '1' : '0', '\n' };

	/* copies from state + *off and advances *off; returns 0 at the end */
	return simple_read_from_buffer(buf, len, off, state, sizeof(state));
}

static const struct file_operations myled_fops = {
	.owner = THIS_MODULE,
	.read  = myled_read,
	.write = myled_write,
};

static struct miscdevice myled_dev = {
	.minor = MISC_DYNAMIC_MINOR,
	.name  = "myled",		/* becomes /dev/myled */
	.fops  = &myled_fops,
	.mode  = 0666,			/* rw for everyone: no sudo needed to use it */
};

module_misc_device(myled_dev);	/* registers on load, removes on unload */

MODULE_LICENSE("GPL");
MODULE_AUTHOR("Josip Herceg");
MODULE_DESCRIPTION("Character device /dev/myled (LED state, no GPIO yet)");
