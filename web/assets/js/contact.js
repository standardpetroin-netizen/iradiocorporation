/* Contact form - client validation + POST /api/contact */
(function () {
  'use strict';
  const { api, toast } = window.IRadio;
  const form = document.getElementById('contactForm');
  if (!form) return;

  const submit = document.getElementById('contactSubmit');
  const emailRe = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

  function setError(name, message) {
    const field = form.querySelector(`[data-field="${name}"]`);
    if (!field) return;
    field.classList.toggle('invalid', !!message);
    const box = field.querySelector('.error');
    if (box) box.textContent = message || '';
  }

  function validate(values) {
    const errors = {};
    if (!values.name.trim()) errors.name = 'Name is required';
    if (!values.email.trim()) errors.email = 'Email is required';
    else if (!emailRe.test(values.email.trim())) errors.email = 'Enter valid email';
    if (!values.message.trim()) errors.message = 'Message is required';
    return errors;
  }

  ['name', 'email', 'message'].forEach((name) => {
    form.elements[name]?.addEventListener('input', () => setError(name, ''));
  });

  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    const values = {
      name: form.elements.name.value,
      email: form.elements.email.value,
      message: form.elements.message.value,
    };
    const errors = validate(values);
    ['name', 'email', 'message'].forEach((name) => setError(name, errors[name]));
    if (Object.keys(errors).length) return;

    submit.disabled = true;
    submit.textContent = 'Sending...';
    try {
      await api.post('/contact', values);
      toast('Message sent successfully!', 'success');
      form.reset();
    } catch (err) {
      if (err.errors) {
        Object.entries(err.errors).forEach(([name, message]) => setError(name, message));
      }
      toast(err.message || 'Could not send your message.', 'error');
    } finally {
      submit.disabled = false;
      submit.textContent = 'Send Message';
    }
  });
})();
